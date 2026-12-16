terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "5.23.0"
    }
  }
}

provider "google" {
  project = "climateiq-test"
}

module "data_pipeline" {
  source        = "../modules/data_pipeline"
  bucket_prefix = "test-"
  source_code_bucket = {
    name     = google_storage_bucket.source.name,
    location = google_storage_bucket.source.location
  }
}

module "export_pipeline" {
  source        = "../modules/export_pipeline"
  bucket_prefix = "test-"
  source_code_bucket = {
    name     = google_storage_bucket.source.name,
    location = google_storage_bucket.source.location
  }
}

module "h3_pipeline" {
  source             = "../modules/h3_pipeline"
  bucket_prefix      = "test-"
  h3_pipeline_bucket = "climateiq-h3-pipeline-1770319032"
  predictions_bucket = "test-climateiq-predictions"
  h3_tiles_bucket    = "climateiq-h3-tiles"
  mapbox_username    = "timonm"
  tileserver_readers = [
    "principal://iam.googleapis.com/projects/772606599070/locations/global/workloadIdentityPools/climateiq.svc.id.goog/subject/ns/tiles/sa/h3-tileserver",
    # The dashboard's deployment uses its namespace's default service account.
    "principal://iam.googleapis.com/projects/772606599070/locations/global/workloadIdentityPools/climateiq.svc.id.goog/subject/ns/app/sa/default",
  ]
  source_code_bucket = {
    name     = google_storage_bucket.source.name,
    location = google_storage_bucket.source.location
  }
}

resource "google_storage_bucket" "source" {
  name     = "test-climateiq-cloud-functions"
  location = "us-central1"
}

resource "google_storage_bucket" "tf_state" {
  name     = "test-climateiq-state"
  location = "us-west1"

  versioning {
    enabled = true
  }
  lifecycle {
    prevent_destroy = true
  }
}

terraform {
  backend "gcs" {
    bucket = "test-climateiq-state"
    prefix = "terraform/state"
  }
}
