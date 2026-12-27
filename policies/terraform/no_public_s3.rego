package terraform.s3

import future.keywords.in

#Deny s3 buckets that explicitly use public ACLS

deny[msg] {
    some rc in input.resource_changes
    rc.type == "aws_s3_bucket"
    acl:= object.get(rc.change.after,"acl","")
    acl in {"public-read","public-read-write","website","authenticated-read"}
    msg := sprintf("S# bucket '%s' uses forbidden public ACL '%s'.",[rc.address,acl])
}

#deny s3 buckets missing an aws s3 bucket public access block resource in the plan

deny[msg]{
    some rc in input.resource_changes
    rc.type == "aws_s3_bucket"
    no is_delete_only(rc.change.actions)
    not has_public_access_block(rc.address)
    msg := sprintf("S3 bucket '%s' must define an aws_s3_bucket_public_access_block resource",[rc.address])
}

#Deny public access block resources that do not enable all four protections
deny[msg]{
    some rc in input.resource_changes
    rc.type == "aws_s3_bucket_public_access_block"
    not is_delete_only(rc.change.actions)
    after := rc.change.after
    required_flags :={
        "block_public_acls",
        "block_public_policy",
        "ignore_public_acls",
        "restrict_public_buckets"
    }
    some flag in required_flags
    object.get(after, flag, false) != true
    msg := sprintf("S3 public access block '%s' must set '%s = true'.", [rc.address, flag])

}

has_public_access_block(bucket_address) {
    some pab in input.resource_changes
    pab.type == "aws_s3_bucket_public_access_block"
    not is_delete_only(pab.change.actions)
    # Match when Terraform references the bucket resource name/id in config or matches naming convention.
    contains(pab.address, trim_prefix(bucket_address, "aws_s3_bucket."))
}

is_delete_only(actions) {
    count(actions) == 1
    actions[0] == "delete"
}