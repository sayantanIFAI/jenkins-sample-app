# Oracle Cloud + Jenkins + Docker auto-deploy

Push to `main` -> Jenkins (checks every 5 minutes) -> test -> build -> deploy -> health check -> automatic restore of the previous image on failure.

**Status:** on a local Hyper-V Ubuntu 24.04.5 VM, `server/setup-server.sh` ran successfully, and the Docker test, build, deploy and rollback worked. The Jenkins pipeline has **not** been run yet, and nothing has been run on Oracle Cloud.

## 1. Oracle Cloud (done in the web console)

1. Sign up at <https://www.oracle.com/cloud/free/>. Pick the home region carefully (Mumbai or Hyderabad): Always Free resources exist only there and it cannot be changed.
2. Compute -> Instances -> Create instance:
   - Image: Canonical Ubuntu 24.04
   - Shape: `VM.Standard.A1.Flex`, 2 OCPU, 12 GB (the Always Free allowance)
   - Boot volume: 80 GB (free total is 200 GB)
   - Public subnet, public IP on; download the SSH private key
   - "Out of capacity" is possible; retry later or in another availability domain.
3. VCN -> Security List -> Ingress: TCP 22 from **your IP/32 only** (edit the existing open rule), TCP 80 and 443 from `0.0.0.0/0`. Do not open 8080 or 8081.
4. Optional: attach a reserved public IP so the address does not change.

**Idle reclaim:** Oracle may reclaim an Always Free instance whose CPU (95th percentile), network and memory all stay under 20% for 7 days. Do not rely on a free instance for a critical service.

## 2. Server setup (once, fresh VM only)

On your laptop, from this folder:

```powershell
scp -i C:\Keys\oracle-private.key -r server ubuntu@YOUR_PUBLIC_IP:~/
```

```powershell
ssh -i C:\Keys\oracle-private.key ubuntu@YOUR_PUBLIC_IP "sudo bash server/setup-server.sh"
```

It must end with `Setup complete`.

## 3. Git repository

Using your own app: copy `Dockerfile`, `compose.yaml`, `Jenkinsfile`, `scripts/`, `.dockerignore`, `.gitignore`, `.gitattributes` into it. Your app must listen on `0.0.0.0:3000`, answer `GET /health`, have `package-lock.json` and an `npm test` script. A build step or another language needs a different `Dockerfile`.

Push to a private GitHub repository, branch `main`. Protect `main` (require pull request and review): anything pushed there is deployed.

## 4. Jenkins

Open the tunnel and leave it running:

```powershell
ssh -i C:\Keys\oracle-private.key -N -L 8080:127.0.0.1:8080 ubuntu@YOUR_PUBLIC_IP
```

1. Open <http://localhost:8080>, unlock, install suggested plugins, create the admin.
2. GitHub: create a fine-grained token, this repository only, Contents = read.
3. Manage Jenkins -> Credentials -> Global -> Add: username with password, ID `github-credentials`, password = the token.
4. New Item -> Pipeline -> "Pipeline script from SCM" -> Git, your repository URL, that credential, branch `*/main`, script path `Jenkinsfile`.
5. **Build Now** once. Polling starts only after this first run.

## 5. Check

- `http://YOUR_PUBLIC_IP/` shows the app.
- Push a small change; a new build starts within about 5 minutes.
- Rollback: push a change that makes `/health` fail. The build must go red and the old version stay up. Revert it.
- `sudo reboot`; the app must return by itself.

## 6. HTTPS (before real users)

Point a domain at the IP, set `server_name` in `/etc/nginx/sites-available/myapp`, then on the server:

```bash
sudo apt install -y certbot python3-certbot-nginx
```

```bash
sudo certbot --nginx -d your.domain.example
```

## Limits

- A few seconds of downtime at each deploy.
- Rollback restores the image only, not database changes.
- A container that turns unhealthy later is not restarted automatically (only one that exits). Add uptime monitoring.
- Jenkins has Docker access, which is root-level control of the server.
- No secrets or database are configured. Keep secrets out of Git.
- No backups are configured. Back up `/var/lib/jenkins` and any application data off the server.
