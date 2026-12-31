# DevOps WoC notes

**App:** FileVault, a Node.js app that uploads files to Azure Blob Storage

**The chain so far:** push code → lint, test and scan → build image → store in registry → Kubernetes cluster ready to run it

## Module 2: Version control

- **Tools:** Git, GitHub
- **What I did:** created my repo, then merged in the FileVault training app
- **Why:** every change is tracked and can be undone
- **Learned:** `origin` is my repo and `upstream` is the original app's repo. Merging two repos with separate histories needs `--allow-unrelated-histories`

## Module 3: Continuous Integration

- **Tools:** GitHub Actions, ESLint, Mocha, SonarQube Cloud
- **What I did:** built a pipeline that runs linting, then 7 unit tests, then a SonarQube scan on every push to `main` and every pull request
- **Why:** it runs where the code lives, with no server to manage
- **Learned:** each job runs on a fresh machine, so the coverage report has to be passed between jobs as an artifact
- **What went wrong:** run #2 failed because the pipeline was still set up for an earlier Python app. Updating it for FileVault fixed it in run #3

## Module 4: Containerisation

- **Tools:** Docker, Docker Compose
- **What I did:** wrote a two-stage Dockerfile and a Compose file, then uploaded a file to Azure from the running container
- **Why:** the app runs the same way on my laptop and in Azure
- **Learned:** containers are disposable, so FileVault's file list needs a volume to survive. Secrets come from `.env` at run time and never go in the image

## Module 5: Container Registry (optional)

- **Tool:** Azure Container Registry (Basic tier)
- **What I did:** pushed `filevault:v1`, deleted my local copy, pulled it back and ran it. The digests matched
- **Why:** it's private, and Azure can pull from it when deploying
- **Learned:** my Mac has an ARM chip, so I had to build for `linux/amd64` to match the machines in Azure


## Module 6: Kubernetes (optional)

- **Tools:** Azure Kubernetes Service, kubectl
- **What I did:** deployed `filevault:v1` from my registry, gave it a public address and a disk for its file list, then deleted the pod to watch it recover
- **Why:** Kubernetes keeps the app running and replaces it if it fails
- **Learned:** pods are disposable, so anything that must last needs a disk. I limited access to my own IP address because the app has no login
- **Limitation:** it can only run one copy, because each pod would keep its own file list. A shared database would fix that


## Module 7: Infrastructure as Code

- **Tools:** Terraform, Azure Kubernetes Service (AKS)
- **What I did:** imported my hand-made registry into Terraform, then created a one-node Kubernetes cluster with permission to pull images from it
- **Why:** the setup is repeatable, can be reviewed like code, and shows changes before making them
- **Learned:** state links the code to real resources. Renaming a resource in code makes Terraform want to destroy and recreate it, unless you update the state too
- **What went wrong:** my first choice of VM size wasn't available on my subscription. The size is a variable, so it was a one-line change


## Module 9: Continuous Deployment

- **Tools:** GitHub Actions, Azure App Service, Azure Key Vault
- **What I did:** extended the pipeline so every merge to `main` builds an image, deploys it and tests the live site
- **Why:** releases are quick and repeatable, and only happen if every check passes
- **Secrets:** the storage key is in Key Vault, and only the app can read it. The pipeline signs in to Azure with a short-lived token, so there's no password in GitHub
- **What went wrong:** my free account allowed no App Service machines in UK South. The region is a variable, so I moved the web app to Sweden Central

## Module 10: Monitoring and Logging

- **Tools:** Prometheus, Grafana, Azure Monitor Logs
- **What I did:** added metrics to the app, built a dashboard and five alert rules, and sent the live site's logs to Azure
- **Why:** metrics show that something is wrong, and logs show why
- **Tested it:** I caused errors on purpose. The alert fired, and the logs traced it to deleting a file that didn't exist
- **Learned:** a site can be "up" and still be failing every request, so checking that it's online isn't enough
- **Found a bug:** a missing file returns a 500 server error, when it should be a 404
- **What went wrong:** the logs were empty at first because the setting that sends them hadn't been created. Azure's monitoring service wasn't switched on for my subscription, so I registered it and applied again

## Module 11: Security (optional)

- **Tools:** OWASP ZAP, npm audit, Azure custom roles
- **What I did:** scanned local copies of the app before and after fixing it, and cut the pipeline's access down to four permissions
- **Why:** each part should only be able to do its own job, so a mistake or a leak does less damage
- **Results:** ZAP medium risks went from 4 to 1, and vulnerable packages from 12 to 0
- **Biggest find:** a file's name could run code in visitors' browsers. ZAP missed it, and it was found by reviewing the code
- **Learned:** scanners are a good start, but they don't replace code review

## Would improve next

- Move the Terraform state from my laptop to shared Azure storage with locking
- Make the SonarQube check required, so code that fails it can't be merged
- Add a login, so the site doesn't have to be limited to my IP address
- Keep the file list in a database, so the app can run more than one copy


## Costs

- Budget: £30
- Stop the cluster at the end of each day: `az aks stop --resource-group rg-filevault-woc --name aks-filevault`
- Start it again: `az aks start --resource-group rg-filevault-woc --name aks-filevault`
- Delete everything after the demo
