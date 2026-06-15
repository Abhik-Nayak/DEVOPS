#!/bin/bash



# Regular variables
APP="my-web-app"
VERSION="2.1.0"
ENV="production"

# Curly braces for clarity
echo "Deploying ${APP} version ${VERSION} to ${ENV}"
echo "Artifact: ${APP}-${VERSION}.tar.gz"

# Default values
DB_HOST="${DB_HOST:-localhost}"
DB_PORT="${DB_PORT:-5432}"
echo "Database: $DB_HOST:$DB_PORT"

# Command substitution
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
CURRENT_USER=$(whoami)
WORKING_DIR=$(pwd)

echo "Deployed by $CURRENT_USER at $TIMESTAMP"
echo "Working directory: $WORKING_DIR"
