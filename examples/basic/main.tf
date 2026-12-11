module "cyber_essentials" {
  source = "../.."

  parent               = "folders/123456789012"
  allowed_customer_ids = ["C01234567"]
  patch_project_ids    = ["my-prod-project"]
}
