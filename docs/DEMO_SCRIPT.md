# Live Demonstration Script (7 minutes)

**Idea:** the release takes a few minutes to run by itself. You start it early and **teach while it runs**. Terminal A shows Kubernetes live on the big screen the whole time, and everything you type goes in Terminal B.

**Files:** put `DEMO_SCRIPT.md` and `demo-env.sh` in the `docs` folder of your project. They are documentation only, so committing them does not trigger a release.

---
## 1. Set up (15 minutes before class)

1. Open **Docker Desktop** and wait until it says it is running.
2. **Window 1 (runner):** open Ubuntu and run `cd ~/actions-runner && ./run.sh`. Wait for "Listening for Jobs". Never close this window.
3. **Window 2:** open Ubuntu, go to the project folder, and load the helpers:
```bash
cd "/mnt/c/Users/User/OneDrive - Sol Plaatje University/Documents/Obuda MSc/Cloud Architecture/Practical/campus-pulse (1)/cicd-kubernetes-project"
source docs/demo-env.sh
use_ns
```
   `use_ns` makes `campus-pulse` the default namespace, so `k get pods` works without typing `-n campus-pulse`.
4. If the computer was restarted, the cluster containers are stopped. Run `startup` (it starts them and waits 40 seconds).
5. Run `preflight`. Every line must say **PASS**. Fix any **FAIL** with the table in section 7.
6. **Prepare the release you will merge live** (use a version one higher than the live one; check with `curl localhost:8080/version`). This example assumes 1.2.1:
```bash
git switch develop && git pull
git switch -c feature/class-demo
sed -i 's/Hello from Campus Pulse on Kubernetes/Hello class, this was deployed live/' k8s/configmap.yaml
echo "1.2.1" > VERSION
git add -A && git commit -m "feat: class demo greeting (release 1.2.1)"
git push -u origin feature/class-demo
```
   On GitHub: pull request **base develop, compare feature/class-demo**, wait for green ticks, merge. Then a second pull request **base main, compare develop**, wait for green ticks, and **leave it open, unmerged**. In class, the release is one click.
7. **Terminal A:** run `k get pods -w` (live pod list; the `-w` means watch). **Terminal B:** your typing window.
8. Browser tabs, in this order: the open pull request, the Actions page, the Packages page, your earlier red failed run, the architecture slide.

## 2. Screen and presenting tips

- **Make text big:** hold Ctrl and scroll the mouse wheel in the terminal until the back row can read it.
- **Split the screen:** in Windows Terminal press Alt+Shift+D to split. Terminal A on the left, Terminal B on the right.
- Press Ctrl+L (or type `clear`) between steps so the screen is never cluttered.
- Turn on **Do Not Disturb**, plug the laptop into power, pause OneDrive, and switch off sleep mode.
- Keep a **mobile hotspot** ready in case the room's internet fails (the pipeline needs GitHub).
- **Record a full rehearsal** with the Windows Game Bar (Windows key + G). It is your backup video.
- **Ask the audience to predict** before each action ("what will happen when I delete this pod?"). It keeps them involved and shows you understand the answer.
- Say the **why** before the command, and the **result** after it.

## 3. The one alias: `k`

| Type this | It means | Why it matters |
|---|---|---|
| `k` | `kubectl` | Short for the real command, so everything you type is genuine Kubernetes. |

Two more things keep typing short without extra aliases:
- `use_ns` sets the default namespace to `campus-pulse` (a **namespace** is a named section of the cluster that keeps our objects together). After that, `k get pods` means `kubectl get pods -n campus-pulse`.
- Press **Tab** to finish long names (try `k get po` then Tab).

Other helpers you can type: `preflight`, `startup`, and the optional shortcuts `d_tour`, `d_selfheal`, `d_scale`, `d_rollout`, `d_restart`, `d_rollback`, which print an on-screen explanation and then run the commands.

---
## 4. The 7-minute run sheet

| Time | Do | Say (and why it matters) |
|---|---|---|
| **0:00** | Show the architecture slide | "A change in Git travels through automatic checks, an image registry and into Kubernetes. Nobody deploys by hand." |
| **0:30** | **Click Merge pull request** | "A merge into the main branch is the only thing that starts a release. This keeps releases controlled and traceable." |
| **0:45** | Open the Actions page, click the newest **CD** run | "Three stages. **Validate** re-runs style checks, tests, the image build and a security scan. **Publish** stores the image under a version label that is never overwritten. **Deploy** runs on my own computer through the runner, using a protected secret." Show the red failed run: "A failing test stops everything after it." |
| **1:30** | Type `k get all` | "Here are the building blocks. A **pod** is one running copy of the app. The **deployment** is the manager that keeps the right number of pods and performs updates. The **service** gives one stable address and shares traffic across the pods." |
| **2:15** | Type `k get configmap,secret` | "A **ConfigMap** holds ordinary settings; a **Secret** holds passwords. They are separate from the image, so I change configuration without rebuilding." |
| **2:35** | Type `k describe deployment campus-pulse \| grep -E 'Replicas\|Strategy\|Liveness\|Readiness\|cpu\|memory'` | "The **readiness probe** asks 'may I receive traffic?'. The **liveness probe** asks 'am I stuck? restart me'. **Requests and limits** reserve and cap processor and memory. The **rolling update** strategy is why updates cause no downtime." |
| **3:00** | Type `k delete $(k get pods -o name \| head -1)` then `k get pods` | "I just killed a pod. Watch Terminal A: the deployment sees one is missing and creates a replacement. The service keeps using the healthy pod, so users notice nothing. This is **self-healing**." |
| **3:40** | Type `k scale deployment campus-pulse --replicas=4` then `k get pods`, then `k scale deployment campus-pulse --replicas=2` | "I only say what I want, and Kubernetes makes it true. More copies means more capacity. I return to 2 because the file in Git says 2: **Git is the source of truth**." |
| **4:20** | Back to the Actions page (approve **Review deployments** if it appears) | "Deploy has started." Point at Terminal A. |
| **4:30** | Watch Terminal A | "A new pod starts, passes its readiness probe, and only then does an old pod go away. At least two pods are always ready. That is the **rolling update**." |
| **6:00** | Type `k rollout status deploy/campus-pulse`, `curl localhost:8080/`, `k rollout history deploy/campus-pulse` | "The greeting changed and the version moved forward. History lists every revision, which is what makes rollback possible." |
| **6:40** | Close | "One merge became a tested, scanned, versioned release with no manual steps. If a test fails, nothing ships." |

(When you type the `|` symbol in the table commands, type it as a plain `|`; the backslash is only there so the table displays correctly.)

**Timing:** do the self-healing and scaling **before minute 5** so they never overlap with the deploy stage. If Deploy has not started by 4:45, keep teaching (repeat the building blocks, or ask a prediction question) and return to it.

## 5. Bonus moves (only if time allows, or if the lecturer asks)

- **A container crash is different from deleting a pod:** `k exec $(k get pods -o name | head -1) -- sh -c 'kill 1'`, then `k get pods`. The pod stays and its **RESTARTS** column goes to 1. *(Rehearse this once before class.)*
- **Rollback:** `k rollout undo deploy/campus-pulse`. One command restores the previous version. Mention that the next merge redeploys from Git.
- **Built-in documentation:** `kubectl explain deployment.spec.strategy.rollingUpdate` shows what each field means, straight from Kubernetes.
- **Debugging:** `k describe pod/<name>` shows the **Events** at the bottom; `k logs pod/<name>` shows the app's logs.

## 6. Questions to ask the audience

1. "If I delete a pod, how many will exist in 10 seconds?"
2. "What happens if the new version's tests fail?" (Nothing is published or deployed.)
3. "Why do we not just use the tag `latest`?" (It hides which code is running and cannot be rolled back reliably.)
4. "Why is the password not in the code?" (Anyone with the code could read it; it is stored in a protected secret.)

## 7. Plan B and troubleshooting

| Problem | Fix |
|---|---|
| `preflight` says Docker not running | Open Docker Desktop and wait one minute |
| Cluster containers FAIL or nodes not Ready | Run `startup` and wait; run `preflight` again |
| Runner FAIL | Window 1: `cd ~/actions-runner && ./run.sh` |
| Jenkins FAIL | `sudo systemctl stop jenkins` |
| Deploy waits forever | Check Window 1 is still "Listening for Jobs"; approve **Review deployments** |
| No internet in the room | Switch to the mobile hotspot. If it still fails, play the rehearsal video |
| Release not finished by 6:30 | Show your screenshots of an earlier rolling update (v1.1.0 or v1.2.0) and say it ran live earlier |

## 8. Quick answers for questions

- **What happens when an update fails?** New pods never become ready, so the old ones keep serving. The pipeline runs `rollout undo` automatically.
- **How do you restore the previous version?** `kubectl rollout undo deployment/campus-pulse`.
- **Container versus pod?** A container is one running process. A pod wraps one or more containers with shared networking and is what Kubernetes schedules.
- **Why version-control the deployment files?** Review, history, repeatability and easy reversal.
- **How does the pipeline reach the cluster securely?** A runner on my own computer connects outward to GitHub, and passwords live in protected secrets, never in the code.
