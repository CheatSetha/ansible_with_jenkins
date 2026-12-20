# Jenkins + Ansible: React App Deployment

Sample Jenkins with Ansible repo for Shortcourse G13.

A Jenkins pipeline builds a React app into a Docker image, pushes it to Docker Hub,
and uses Ansible to deploy it to a worker server with Docker Compose.

```
GitHub (app code) -> Jenkins: build image -> Docker Hub -> Ansible -> worker2 (port 3000)
```

App source: [keoKAY/reactjs-devop8-template](https://github.com/keoKAY/reactjs-devop8-template)

## Project structure

| Path | Purpose |
|---|---|
| `pipe/Jenkinsfile` | Pipeline definition |
| `ansible/ansible.cfg` | Points Ansible to the inventory |
| `ansible/inventory.ini` | Worker address, SSH user and key path |
| `ansible/playbooks/deploy-svc.yaml` | Deploys the app and checks that it responds |
| `ansible/configs/react-compose.yaml` | Compose template; the pipeline sets the image |
| `trivy/scan.sh` | Runs Trivy in Docker and writes the reports |
| `trivy/report.tpl` | Layout of the Trivy report |
| `trivy/report.css` | Style shared by both reports |
| `owasp/index.html.vsl` | Layout of the OWASP report |
| `trivy/summary.tpl` | Short summary shown in the build log |
| `autopush.sh` | Helper that adds, commits and pushes **all** changes |

## Pipeline stages

1. **Git Checkout**: clone the React app
2. **Checkout Ansible**: clone this repository (Ansible and Trivy files) into `infra/`
3. **Install Dependencies**: run `npm ci` with the Jenkins `NodeJS` tool
4. **OWASP Dependency Check**: check the packages and publish the **OWASP Report**
5. **Sonarqube Scan** and **Wait for Quality Gate**: currently disabled (`expression { false }`)
6. **Build Image**: build `reactjs-special-g13:v1.0.<build number>`
7. **Trivy Image Scan**: scan the built image and publish the **Trivy Report**
8. **Push**: push the image to Docker Hub
9. **Deploy**: from `infra/ansible`, ping the worker, then run the Ansible playbook

Jenkins uses the inventory and playbook from GitHub, so push your changes before you build.

## Requirements

- **Jenkins server**: Docker, Ansible and Git, with the `jenkins` user in the `docker` group
- **Jenkins plugins**: Pipeline, Git, Credentials Binding, HTML Publisher, NodeJS, OWASP Dependency-Check, SonarQube Scanner
- **Worker**: Docker with the Compose plugin, and an SSH user in the `docker` group
- **Firewall**: port 22 open to the Jenkins server, port 3000 open to visitors
- **Docker Hub**: a public image repository, because the worker does not log in to Docker Hub

## Setup

### 1. SSH key

Run on the Jenkins server. Skip this if the key already exists.

```bash
sudo -u jenkins mkdir -p -m 700 /var/lib/jenkins/.ssh
sudo -u jenkins ssh-keygen -t ed25519 -N "" -C gcp-lab -f /var/lib/jenkins/.ssh/jenkins_key
sudo cat /var/lib/jenkins/.ssh/jenkins_key.pub
```

Add the public key to the worker. On Google Cloud: **VM instances > worker > Edit > SSH Keys**.
Google Cloud uses the text at the end of the key (`gcp-lab`) as the login username.

Never commit the private key.

### 2. Inventory

Set the worker's address and user in `ansible/inventory.ini`:

```ini
ansible_user=gcp-lab
ansible_ssh_private_key_file=~/.ssh/jenkins_key

[workers]
worker2 ansible_host=<WORKER_IP>
```

`~` is the home folder of the user running Ansible, so each user needs their own copy of the key.

### 3. Docker Hub credential

In **Manage Jenkins > Credentials > Global > Add Credentials**:

- Kind: **Username with password**
- Username: your Docker Hub username
- Password: a Docker Hub access token with read and write access
- ID: `DOCKERHUB`

### 4. Security check tools

In **Manage Jenkins > Tools**, add:

- A NodeJS installation named `NodeJS`
- A Dependency-Check installation named `OWASP-Dependency-Check`

Then add a credential of kind **Secret text** with your NVD API key and the ID `NVD-API-KEY`.

### 5. Jenkins job

Create a **Pipeline** job using **Pipeline script from SCM**:

- SCM: **Git**, with the URL of this repository
- Branch: `*/master`
- Script Path: `pipe/Jenkinsfile`

Click **Build Now**, then open `http://<WORKER_IP>:3000`.

If you paste the script into the job instead (**Pipeline script**), paste it again after every
change to `pipe/Jenkinsfile`.

If you fork this repository, change the URL in the `Checkout Ansible` stage to your fork.

## Security checks

After a build, open **OWASP Report** or **Trivy Report** in the job's left menu.
The checks only report: vulnerabilities do not stop the deployment.

The first OWASP run downloads the whole vulnerability database, so it takes longer than later runs.

OWASP checks the npm packages. Trivy checks the Docker image, including its system packages.

To scan a local image yourself, from this folder:

```bash
trivy/scan.sh <image>:<tag> trivy-report
```

## Run Ansible manually

```bash
cd ansible
ansible worker2 -m ping
ansible-playbook playbooks/deploy-svc.yaml -e "react_image=<dockerhub-user>/reactjs-special-g13:<tag>"
```

To roll back, run the playbook with an older tag.

## Troubleshooting

| Problem | What to check |
|---|---|
| `Permission denied (publickey)` | The username and key match, and the public key is on the worker |
| `no such identity` | `~/.ssh/jenkins_key` exists for the user running Ansible |
| `Could not find credentials entry with ID 'DOCKERHUB'` | The Jenkins credential ID is exactly `DOCKERHUB` |
| `provided hosts list is empty` or `playbook ... could not be found` | The `Checkout Ansible` stage ran, and Deploy uses `dir('infra/ansible')` |
| `Could not match supplied host pattern` | The host or group name exists in `inventory.ini` |
| Worker cannot pull the image | The Docker Hub repository is public and the tag exists |
| Connection times out | The firewall allows the port, and the worker's IP has not changed. If it changed after a restart, update `inventory.ini` and push |

## Note

SSH host key checking is turned off in `inventory.ini` to keep the lab simple.
Turn it on for real environments.
