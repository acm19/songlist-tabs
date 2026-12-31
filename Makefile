.DELETE_ON_ERROR:

MVN ?= mvn
SERVERLESS ?= npx serverless
AWS ?= aws
ARTIST_NAME ?=
STAGE ?= dev
AWS_REGION ?= eu-west-1
STACK_NAME ?= songlist-tabs-$(STAGE)
BUCKET ?=

.DEFAULT_GOAL := help

.PHONY: help
.SILENT: help
help:
	echo "Available targets:"
	echo ""
	echo "Build and test:"
	echo "  make test                         - Run Maven tests and verification"
	echo "  make build                        - Build the shaded Lambda JAR"
	echo "  make clean                        - Remove build and Serverless artefacts"
	echo ""
	echo "Deployment:"
	echo "  make package                      - Build the JAR and package the Serverless service"
	echo "  make deploy ARTIST_NAME=<artist>  - Build and deploy the service to AWS"
	echo "  make empty-bucket                 - Delete all objects, versions, and delete markers from the deployment bucket"
	echo "  make remove                       - Empty the deployment bucket and remove the service from AWS"
	echo ""
	echo "Variables:"
	echo "  ARTIST_NAME  - StreamerSonglist artist name (required for deploy)"
	echo "  STAGE        - Serverless stage (default: $(STAGE))"
	echo "  AWS_REGION   - AWS region (default: $(AWS_REGION))"
	echo "  STACK_NAME   - CloudFormation stack name (default: $(STACK_NAME))"
	echo "  BUCKET       - Override S3 deployment bucket name (default: resolved from stack)"
	echo "  MVN          - Maven command (default: $(MVN))"
	echo "  SERVERLESS   - Serverless CLI command (default: $(SERVERLESS))"
	echo "  AWS          - AWS CLI command (default: $(AWS))"

.PHONY: test
.SILENT: test
test:
	echo "Running tests..."
	$(MVN) verify
	echo "✓ Tests passed"

.PHONY: build
.SILENT: build
build:
	echo "Building shaded Lambda JAR..."
	$(MVN) package
	echo "✓ Build complete"

.PHONY: package
.SILENT: package
package: build
	echo "Packaging Serverless service..."
	$(SERVERLESS) package --stage "$(STAGE)" --region "$(AWS_REGION)"
	echo "✓ Package complete"

.PHONY: check-artist-name
.SILENT: check-artist-name
check-artist-name:
	if [ -z "$(strip $(ARTIST_NAME))" ]; then \
		echo "Error: ARTIST_NAME is required (e.g. make deploy ARTIST_NAME=your-artist)" >&2; \
		exit 1; \
	fi

.PHONY: deploy
.SILENT: deploy
deploy: check-artist-name build
	echo "Deploying songlist-tabs for artist '$(ARTIST_NAME)'..."
	ARTIST_NAME="$(ARTIST_NAME)" $(SERVERLESS) deploy --stage "$(STAGE)" --region "$(AWS_REGION)"
	echo "✓ Deployment complete"

.PHONY: empty-bucket
.SILENT: empty-bucket
empty-bucket:
	bucket="$(BUCKET)"; \
	if [ -z "$$bucket" ]; then \
		bucket="$$($(AWS) cloudformation describe-stack-resource \
			--region "$(AWS_REGION)" \
			--stack-name "$(STACK_NAME)" \
			--logical-resource-id ServerlessDeploymentBucket \
			--query 'StackResourceDetail.PhysicalResourceId' \
			--output text)" || exit 1; \
	fi; \
	if [ -z "$$bucket" ] || [ "$$bucket" = "None" ]; then \
		echo "Error: could not determine deployment bucket for stack '$(STACK_NAME)'" >&2; \
		exit 1; \
	fi; \
	echo "Emptying S3 bucket '$$bucket' (including all versions and delete markers)..."; \
	while true; do \
		resp="$$($(AWS) s3api list-object-versions \
			--region "$(AWS_REGION)" \
			--bucket "$$bucket" \
			--max-keys 1000 \
			--no-paginate \
			--output json)" || exit 1; \
		batch="$$(printf '%s' "$$resp" | jq -c '{Objects: ([(.Versions // [])[], (.DeleteMarkers // [])[] | {Key, VersionId}] | .[0:1000])}')" || exit 1; \
		count="$$(printf '%s' "$$batch" | jq '.Objects | length')" || exit 1; \
		[ "$$count" -eq 0 ] && break; \
		echo "Deleting $$count object version(s)..."; \
		del_resp="$$($(AWS) s3api delete-objects \
			--region "$(AWS_REGION)" \
			--bucket "$$bucket" \
			--delete "$$batch" \
			--output json)" || exit 1; \
		err_count="$$(printf '%s' "$$del_resp" | jq '(.Errors // []) | length')" || exit 1; \
		if [ "$$err_count" -gt 0 ]; then \
			printf '%s\n' "$$del_resp" | jq '.Errors' >&2; \
			exit 1; \
		fi; \
	done; \
	echo "✓ Bucket '$$bucket' emptied"

.PHONY: remove
.SILENT: remove
remove: empty-bucket
	echo "Removing songlist-tabs deployment..."
	$(SERVERLESS) remove --stage "$(STAGE)" --region "$(AWS_REGION)"
	echo "✓ Service removed"

.PHONY: clean
.SILENT: clean
clean:
	echo "Cleaning build and Serverless artefacts..."
	$(MVN) clean
	rm -rf .serverless
	echo "✓ Clean complete"
