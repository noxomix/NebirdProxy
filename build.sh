#!/bin/bash

# Build and push Docker image for NetbirdProxy

IMAGE_NAME="bppservers/netbirdserverless"
IMAGE_TAG="${1:-latest}"
FULL_IMAGE_NAME="${IMAGE_NAME}:${IMAGE_TAG}"

echo "Building Docker image: ${FULL_IMAGE_NAME}"
docker build -t ${FULL_IMAGE_NAME} .

if [ $? -eq 0 ]; then
    echo "Build successful. Pushing to registry..."
    sudo docker push ${FULL_IMAGE_NAME}

    if [ $? -eq 0 ]; then
        echo "Successfully pushed ${FULL_IMAGE_NAME}"
    else
        echo "Failed to push image"
        exit 1
    fi
else
    echo "Build failed"
    exit 1
fi