package terraform.tags

import future.keywords.in
required_tags := {"Environment","Owner","Project"}

# Resource types that must carry organizationa; metadata tags
taggable_types := {
    "aws_s3_bucket"
}

deny[msg] {
    some rc in input.resource_changes
    rc.type in taggable_types
    not is_delete_only(rc.change.actions)

    # Support both `tags` and `tags_all` depending on provider defaults.
    tags := object.get(rc.change.after, "tags", {})
    tags_all := object.get(rc.change.after, "tags_all", {})
    merged := object.union(tags, tags_all)

    provided_keys := {k | some k, _ in merged}
    missing := required_tags - provided_keys
    count(missing) > 0

    msg := sprintf(
        "Resource '%s' is missing required tags: %v",
        [rc.address, sort([m | some m in missing])],
    )
}

is_delete_only(actions) {
    count(actions) == 1
    actions[0] == "delete"
}