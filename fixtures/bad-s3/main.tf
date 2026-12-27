resource "aws_s3_bucket" "noncompliant_bucket" {
  bucket = "example-noncompliant-public-bucket"
  acl = "public-read"

  tags = {
    Environment = "dev"
  }
}

resource "aws_s3_bucket_public_access_block" "noncompliant_bucket" {
  bucket = aws_s3_bucket.noncompliant_bucket.id

  block_public_acls       = false
  block_public_policy     = true
  ignore_public_acls      = false
  restrict_public_buckets = true
}