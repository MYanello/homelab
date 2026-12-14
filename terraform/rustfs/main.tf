resource "aws_s3_bucket" "vm_images" {
  bucket = "vm-images"
}

resource "rustfs_policy" "packer" {
  name = "system:serviceaccount:argo-workflows:packer-build"
  statement = [
    {
      effect    = "Allow"
      action    = ["s3:GetBucketLocation"]
      ressource = [aws_s3_bucket.vm_images.arn]
    },
    {
      effect = "Allow"
      action = [
        "s3:GetObject",
        "s3:PutObject",
        "s3:ListMultipartUploadParts",
        "s3:AbortMultipartUpload",
      ]
      ressource = ["${aws_s3_bucket.vm_images.arn}/packer/*"]
    },
  ]
}

resource "rustfs_policy" "ipxe" {
  name = "system:serviceaccount:ipxe:ipxe"
  statement = [
    {
      effect    = "Allow"
      action    = ["s3:GetBucketLocation", "s3:ListBucket"]
      ressource = [aws_s3_bucket.vm_images.arn]
    },
    {
      effect = "Allow"
      action = [
        "s3:GetObject",
        "s3:ListMultipartUploadParts",
      ]
      ressource = [
        "${aws_s3_bucket.vm_images.arn}/packer/*",
        "${aws_s3_bucket.vm_images.arn}/ipxe/*",
      ]
    },
  ]
}
