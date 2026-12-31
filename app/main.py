
import os
from fastapi import FastAPI

app = FastAPI(
    title="Zero-Downtime Deployment API",
    description="Production deployment demonstration API",
    version="1.0.0",
)

APP_NAME = os.getenv("APP_NAME", "zero-downtime-api")
APP_VERSION = os.getenv("APP_VERSION", "blue-v1")
APP_ENV = os.getenv("APP_ENV", "development")


@app.get("/")
def root():
    return {
        "application": APP_NAME,
        "version": APP_VERSION,
        "environment": APP_ENV,
        "message": "Zero-downtime deployment API is running",
    }


@app.get("/health")
def health():
    return {
        "status": "healthy",
        "version": APP_VERSION,
    }


@app.get("/ready")
def readiness():
    return {
        "status": "ready",
        "version": APP_VERSION,
    }


@app.get("/version")
def version():
    return {
        "application": APP_NAME,
        "version": APP_VERSION,
    }
