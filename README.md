# Songlist Tabs

[![Execute Java tests](https://github.com/acm19/songlist-tabs/actions/workflows/test.yml/badge.svg)](https://github.com/acm19/songlist-tabs/actions/workflows/test.yml)
[![Validate Serverless](https://github.com/acm19/songlist-tabs/actions/workflows/serverless.yml/badge.svg)](https://github.com/acm19/songlist-tabs/actions/workflows/serverless.yml)

`songlist-tabs` retrieves the current song in `streamersonglist.com` for an artist and redirect to the chords URL configured in the `comment` of that song.

## Usage

A `Makefile` is provided to build, test, and deploy the service locally. Run `make` or `make help` to list all available targets.

### Prerequisites

- Java 21+ and Maven (`mvn`)
- Node.js / `npx` (or the Serverless Framework CLI) and configured AWS credentials for deployment
- AWS CLI (`aws`) and `jq` (for emptying the deployment S3 bucket before stack removal)

### Common commands

```sh
make test                           # Run Maven tests and verification
make build                          # Build the shaded Lambda JAR
make package                        # Build the JAR and package the Serverless service
make deploy ARTIST_NAME=your-artist # Build and deploy to AWS for the given artist
make empty-bucket                   # Delete all objects, versions, and delete markers from the deployment bucket
make remove                         # Empty the deployment bucket and remove the deployed service from AWS
make clean                          # Remove build and Serverless artefacts
```

`ARTIST_NAME` can be passed to `make` as shown above or exported in your environment. Override `STAGE`, `AWS_REGION`, `STACK_NAME`, `BUCKET`, `MVN`, `SERVERLESS`, or `AWS` if you need custom settings (for example, `make empty-bucket BUCKET=my-deployment-bucket`).

## Contributing
Pull requests are welcome. For major changes, please open an issue first to discuss what you would like to change.

Please make sure to update tests as appropriate.
