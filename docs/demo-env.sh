# =============================================================================
# demo-env.sh - aliases and helpers for the live Kubernetes demonstration.
#
# HOW TO USE (in the Ubuntu window, inside the project folder):
#     source docs/demo-env.sh
#     preflight            # green PASS / red FAIL checklist before you present
#
# Everything here only SAVES TYPING or PRINTS EXPLANATIONS. The real commands
# are always shown on screen, so the audience sees what Kubernetes is doing.
# =============================================================================

export NS=campus-pulse        # the Kubernetes namespace our app lives in

# ---- The only alias ------------------------------------------------------------
# "k" is simply short for "kubectl" - nothing hidden. Every command on screen is
# real kubectl, so the audience learns the true command names.
alias k='kubectl'

# Make the namespace the default ONCE, so you do not have to type -n campus-pulse.
# Kubernetes stores this in your "context" (cluster + user + default namespace).
# Run this once: use_ns        (undo any time: kubectl config set-context --current --namespace=default)
use_ns() { kubectl config set-context --current --namespace="$NS"; }

# Tab completion: type "k get po" then press Tab, and it finishes the word.
if command -v kubectl >/dev/null 2>&1; then
  source <(kubectl completion bash) 2>/dev/null
  complete -o default -F __start_kubectl k 2>/dev/null
fi

# ---- Printing helpers ---------------------------------------------------------
# banner "title" "why": prints a heading and a one-line explanation for the audience.
banner() {
  printf '\n\033[1;36m=== %s ===\033[0m\n' "$1"
  printf '\033[0;33mWhy: %s\033[0m\n\n' "$2"
}
# run <command...>: shows the command in green, then runs it.
run() { printf '\033[1;32m$ %s\033[0m\n' "$*"; "$@"; }
# first_pod: prints the name of the first pod, e.g. pod/campus-pulse-abc12
first_pod() { kubectl -n "$NS" get pods -o name | head -1; }

# ---- Starting things after a reboot ------------------------------------------
# Run only if Docker Desktop is open but the cluster containers are stopped.
startup() {
  banner "Starting the cluster" "kind runs Kubernetes inside Docker containers; they stop when the computer restarts."
  run docker start campus-control-plane campus-worker
  echo "Waiting 40 seconds for Kubernetes to wake up..."; sleep 40
  run kubectl get nodes
}

# ---- Pre-flight checklist -----------------------------------------------------
_chk() {  # _chk "description" command...   -> prints PASS or FAIL
  local desc="$1"; shift
  if "$@" >/dev/null 2>&1; then
    printf '  \033[32mPASS\033[0m  %s\n' "$desc"
  else
    printf '  \033[31mFAIL\033[0m  %s\n' "$desc"; PF_FAILS=$((PF_FAILS + 1))
  fi
}
_docker_up()      { docker info; }
_cluster_up()     { [ "$(docker ps --format '{{.Names}}' | grep -c '^campus-')" = 2 ]; }
_nodes_ready()    { [ "$(kubectl get nodes --no-headers | awk '$2=="Ready"' | wc -l)" = 2 ]; }
_two_pods_ready() { [ "$(kubectl -n "$NS" get deploy campus-pulse -o jsonpath='{.status.readyReplicas}')" = 2 ]; }
_app_answers()    { curl -fsS --max-time 3 localhost:8080/health; }
_runner_up()      { pgrep -f '[R]unner.Listener'; }
_jenkins_off()    { ! pgrep -f '[j]enkins.war'; }

preflight() {
  PF_FAILS=0
  banner "Pre-flight checklist" "Finding a problem now costs seconds; finding it in front of the class costs marks."
  _chk "Docker is running"                          _docker_up
  _chk "Both cluster containers are running"        _cluster_up
  _chk "Both Kubernetes nodes are Ready"            _nodes_ready
  _chk "Deployment has exactly 2 ready pods"        _two_pods_ready
  _chk "App answers on http://localhost:8080"       _app_answers
  _chk "Self-hosted runner is running (Window 1)"   _runner_up
  _chk "Jenkins is stopped (it would steal port 8080)" _jenkins_off
  echo
  printf 'Live version : %s\n' "$(curl -s --max-time 3 localhost:8080/version 2>/dev/null)"
  printf 'VERSION file : %s\n' "$(cat VERSION 2>/dev/null)"
  printf 'Current branch: %s\n' "$(git branch --show-current 2>/dev/null)"
  echo
  if [ "$PF_FAILS" = 0 ]; then
    printf '\033[1;32mAll checks passed. You are ready to present.\033[0m\n'
  else
    printf '\033[1;31m%s check(s) failed. See the Troubleshooting table in docs/DEMO_SCRIPT.md\033[0m\n' "$PF_FAILS"
  fi
}

# ---- Optional demo shortcuts (print the explanation, then run the commands) ----
d_tour() {
  banner "The building blocks" "Each object has one job; together they make the app reliable."
  run kubectl -n "$NS" get all
  run kubectl -n "$NS" get configmap,secret
  run kubectl explain deployment.spec.strategy.rollingUpdate
}
d_selfheal() {
  banner "Self-healing" "A Deployment keeps the desired number of pods. If one dies, it makes a new one."
  local p; p=$(first_pod)
  run kubectl -n "$NS" delete "$p" --wait=false
  sleep 2; run kubectl -n "$NS" get pods
}
d_restart() {
  banner "Container crash and automatic restart" "Different from deleting a pod: the pod stays, its container is restarted (see RESTARTS)."
  local p; p=$(first_pod)
  run kubectl -n "$NS" exec "$p" -- sh -c 'kill 1'
  sleep 6; run kubectl -n "$NS" get pods
}
d_scale() {
  banner "Scaling" "You declare how many copies you want; Kubernetes makes it true. More copies = more capacity."
  run kubectl -n "$NS" scale deployment campus-pulse --replicas=4
  run kubectl -n "$NS" rollout status deployment/campus-pulse --timeout=90s
  run kubectl -n "$NS" get pods
  banner "Scaling back down" "Git says 2 replicas, so we return to the declared state."
  run kubectl -n "$NS" scale deployment campus-pulse --replicas=2
  sleep 3; run kubectl -n "$NS" get pods
}
d_rollout() {
  banner "Rolling update result" "New pods must pass the readiness probe before old ones are removed: zero downtime."
  run kubectl -n "$NS" rollout status deployment/campus-pulse --timeout=180s
  run curl -s localhost:8080/
  echo; run curl -s localhost:8080/version
  echo; run kubectl -n "$NS" rollout history deployment/campus-pulse
}
d_rollback() {
  banner "Rollback (bonus)" "If a release is bad, one command restores the previous ReplicaSet. Git/CD will redeploy on the next merge."
  run kubectl -n "$NS" rollout undo deployment/campus-pulse
  run kubectl -n "$NS" rollout status deployment/campus-pulse --timeout=120s
  echo; run curl -s localhost:8080/version
}

echo "Demo environment loaded. Type 'preflight' to check everything."
