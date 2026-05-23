package test

import (
	"testing"

	"github.com/gruntwork-io/terratest/modules/terraform"
	"github.com/stretchr/testify/assert"
)

// TestLakehouseDevEnvironment validates the dev environment configuration.
// This is a placeholder that demonstrates how to structure infrastructure tests.
// In a real implementation, you would:
// 1. Deploy to a test AWS account
// 2. Validate resources were created correctly
// 3. Run integration checks
// 4. Destroy the infrastructure
func TestLakehouseDevEnvironment(t *testing.T) {
	t.Parallel()

	terraformOptions := terraform.WithDefaultRetryableErrors(t, &terraform.Options{
		TerraformDir: "../../environments/dev",

		// Variables to pass to Terraform
		Vars: map[string]interface{}{
			"project":     "lakehouse-test",
			"environment": "dev",
			"aws_region":  "us-east-1",
		},

		// Disable colors for cleaner CI output
		NoColor: true,
	})

	// Clean up resources after test
	defer terraform.Destroy(t, terraformOptions)

	// Deploy the infrastructure
	terraform.InitAndApply(t, terraformOptions)

	// Validate outputs
	vpcID := terraform.Output(t, terraformOptions, "vpc_id")
	assert.NotEmpty(t, vpcID, "VPC ID should not be empty")

	rawBucketID := terraform.Output(t, terraformOptions, "raw_bucket_id")
	assert.Contains(t, rawBucketID, "lakehouse-test-dev-raw")

	curatedBucketID := terraform.Output(t, terraformOptions, "curated_bucket_id")
	assert.Contains(t, curatedBucketID, "lakehouse-test-dev-curated")

	workflowName := terraform.Output(t, terraformOptions, "glue_workflow_name")
	assert.Contains(t, workflowName, "daily-pipeline")

	athenaWorkgroup := terraform.Output(t, terraformOptions, "athena_workgroup_name")
	assert.Contains(t, athenaWorkgroup, "workgroup")
}

// TestLakehouseModuleValidation performs terraform validate on all modules.
func TestLakehouseModuleValidation(t *testing.T) {
	t.Parallel()

	modules := []string{
		"../../modules/networking",
		"../../modules/storage",
		"../../modules/catalog",
		"../../modules/ingestion",
		"../../modules/processing",
		"../../modules/query",
		"../../modules/governance",
		"../../modules/security",
		"../../modules/monitoring",
	}

	for _, modulePath := range modules {
		modulePath := modulePath // capture range variable
		t.Run(modulePath, func(t *testing.T) {
			t.Parallel()

			terraformOptions := &terraform.Options{
				TerraformDir: modulePath,
				NoColor:      true,
			}

			// Just validate syntax, don't apply
			terraform.Init(t, terraformOptions)
			terraform.Validate(t, terraformOptions)
		})
	}
}
