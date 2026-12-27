resource "aws_s3_bucket" "compliant_bucket" {
  bucket = "example-compliant-artifacts-bucket"

  tags = {
    Environment = "dev"
    Owner       = "platform-team"
    Project     = "infra-policy-supplychain-gate"
  }
}

resource "aws_s3_bucket_public_access_block" "compliant_bucket" {
  bucket = aws_s3_bucket.compliant_bucket.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}