terraform {
  required_providers {
    coder = {
      source = "coder/coder"
    }
    docker = {
      source = "kreuzwerker/docker"
    }
    null = {
      source = "hashicorp/null"
    }
  }
}

locals {
  username = "student"
}

variable "docker_socket" {
  default     = ""
  description = "(Optional) Docker socket URI"
  type        = string
}

variable "assignments_repo_url" {
  type        = string
  description = "Git URL for the assignments repository"
  default     = "https://github.com/ordotools/computer-science-1-python.git"
}

provider "docker" {
  host = var.docker_socket != "" ? var.docker_socket : null
}

data "coder_provisioner" "me" {}
data "coder_workspace" "me" {}
data "coder_workspace_owner" "me" {}

resource "coder_agent" "main" {
  arch = data.coder_provisioner.me.arch
  os   = "linux"

  startup_script_behavior = "blocking"

  startup_script = file("${path.module}/scripts/startup.sh")

  env = {
    GIT_AUTHOR_NAME        = coalesce(data.coder_workspace_owner.me.full_name, data.coder_workspace_owner.me.name)
    GIT_AUTHOR_EMAIL       = "${data.coder_workspace_owner.me.email}"
    GIT_COMMITTER_NAME     = coalesce(data.coder_workspace_owner.me.full_name, data.coder_workspace_owner.me.name)
    GIT_COMMITTER_EMAIL    = "${data.coder_workspace_owner.me.email}"
    ASSIGNMENTS_REPO_URL   = var.assignments_repo_url
  }

  metadata {
    display_name = "CPU"
    key          = "cpu"
    script       = "coder stat cpu"
    interval     = 10
    timeout      = 1
  }

  metadata {
    display_name = "RAM"
    key          = "ram"
    script       = "coder stat mem"
    interval     = 10
    timeout      = 1
  }

  metadata {
    display_name = "Disk"
    key          = "disk"
    script       = "coder stat disk --path $HOME"
    interval     = 60
    timeout      = 1
  }
}

# VS Code in browser - custom implementation for lockdown
resource "coder_app" "code-server" {
  count        = data.coder_workspace.me.start_count
  agent_id     = coder_agent.main.id
  slug         = "code-server"
  display_name = "VS Code"
  icon         = "/icon/code.svg"
  url          = "http://localhost:13337/?folder=/home/${local.username}/assignments"
  subdomain    = false
  share        = "owner"
}

resource "coder_script" "code-server" {
  agent_id     = coder_agent.main.id
  display_name = "code-server"
  icon         = "/icon/code.svg"
  run_on_start = true
  script       = file("${path.module}/scripts/start-code-server.sh")
}

# Persistent home directory
resource "docker_volume" "home_volume" {
  name = "coder-${data.coder_workspace.me.id}-home"
  lifecycle {
    ignore_changes = all
  }
  labels {
    label = "coder.owner"
    value = data.coder_workspace_owner.me.name
  }
  labels {
    label = "coder.owner_id"
    value = data.coder_workspace_owner.me.id
  }
  labels {
    label = "coder.workspace_id"
    value = data.coder_workspace.me.id
  }
  labels {
    label = "coder.workspace_name_at_creation"
    value = data.coder_workspace.me.name
  }
}

# Copy files into build directory for Docker build context
# Note: Files are copied at apply time, not plan time, so we can't reference them in triggers
resource "null_resource" "copy_files" {
  # Trigger on dockerfile changes to ensure we re-copy files when needed
  triggers = {
    dockerfile_hash = filemd5("${path.module}/build/Dockerfile")
  }

  provisioner "local-exec" {
    command = <<-EOT
      mkdir -p ${path.module}/build/files
      if [ -f ${path.module}/files/.bashrc.restricted ]; then
        cp ${path.module}/files/.bashrc.restricted ${path.module}/build/files/.bashrc.restricted
      fi
      if [ -f ${path.module}/files/settings.json ]; then
        cp ${path.module}/files/settings.json ${path.module}/build/files/settings.json
      fi
      if [ -f ${path.module}/files/product.json ]; then
        cp ${path.module}/files/product.json ${path.module}/build/files/product.json
      fi
      if [ -f ${path.module}/files/custom.css ]; then
        cp ${path.module}/files/custom.css ${path.module}/build/files/custom.css
      fi
    EOT
  }
}

# Build custom image with "student" user
resource "docker_image" "student" {
  depends_on = [null_resource.copy_files]
  name = "coder-student-${data.coder_workspace.me.id}"
  build {
    context    = "${path.module}/build"
    dockerfile = "Dockerfile"
  }
  triggers = {
    dockerfile_hash        = filemd5("${path.module}/build/Dockerfile")
    lockdown_script_hash  = filemd5("${path.module}/build/lockdown-network.sh")
    # Note: files/* are copied by null_resource, so we trigger on that instead
    copy_files_id = null_resource.copy_files.id
  }
}

# The workspace container
resource "docker_container" "workspace" {
  count    = data.coder_workspace.me.start_count
  image    = docker_image.student.name
  name     = "coder-${data.coder_workspace_owner.me.name}-${lower(data.coder_workspace.me.name)}"
  hostname = data.coder_workspace.me.name

  entrypoint = ["sh", "-c", "/usr/local/bin/lockdown-network.sh; ${replace(coder_agent.main.init_script, "/localhost|127\\.0\\.0\\.1/", "host.docker.internal")}"]
  env        = ["CODER_AGENT_TOKEN=${coder_agent.main.token}"]

  # Required for iptables network lockdown
  capabilities {
    add = ["NET_ADMIN"]
  }

  host {
    host = "host.docker.internal"
    ip   = "host-gateway"
  }

  volumes {
    container_path = "/home/${local.username}"
    volume_name    = docker_volume.home_volume.name
    read_only      = false
  }

  # Resource limits
  memory     = 2048
  cpu_shares = 512

  labels {
    label = "coder.owner"
    value = data.coder_workspace_owner.me.name
  }
  labels {
    label = "coder.owner_id"
    value = data.coder_workspace_owner.me.id
  }
  labels {
    label = "coder.workspace_id"
    value = data.coder_workspace.me.id
  }
  labels {
    label = "coder.workspace_name"
    value = data.coder_workspace.me.name
  }
}
