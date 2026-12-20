#!/usr/bin/env bash

# Memos for the Webship Workspace: run the open-source, self-hosted notes app (its official release
# binary, checked against the release's checksums) in a container, add the site script of the step
# pack (the accounts and their made-up notes, the counts, the tidy-up), run the binary's own
# commands, add its accounts, and wire its step pack into the testing setup.
#
# Placed by `plugins.sh --install memos` in core/scripts/plugins/memos/functions/, where bootstrap
# sources it after the core's own functions. Everything runs in the project's container (DDEV by
# default), never on the host: the binary is bin/memos, its data data/ (SQLite), and the web
# container runs it as a daemon on port 5230. The router sends the project's address to it.
#
# DDEV has no project type for Memos, so a Memos project is recognised by a file
# (.ddev/config.memos.yaml, written by the builder), and four names are the ones the core's tools
# look for:
#   set_memos_users          the default accounts               (cmd-tools-add-users.sh <project> memos)
#   add_memos_users          write them into the app            (the same tool, and --add-users of the builder)
#   cancel_memos_users       remove them                        (cmd-tools-cancel-users.sh <project> memos)
#   testing_configure_memos  the step pack in the testing stack (cmd-tools-testing.sh <project>)

# The step pack a Memos app is tested with, the release line it is required at, and where the
# site script comes from: the pack's site/ folder, from npm, or from the tarball or folder
# MEMOS_STEPS_SOURCE names.
readonly MEMOS_STEPS_PACKAGE='@webship-js/memos-steps';
readonly MEMOS_STEPS_VERSION='^2.0.0';

# The release of the app a project is made with (the release the step pack was proven on).
readonly MEMOS_DEFAULT_RELEASE='26.11.3';

# The port the app listens on in the web container.
readonly MEMOS_PORT='5230';

# The default accounts, the ones a scenario signs in as. The app has two roles: administrator is the
# instance's first account, an Admin (the members and the instance's settings); user and user2 are
# Users (two, so a scenario shows what one may read of the other's notes). They sign in with their
# username. Accounts are configuration, created once in the app; a test suite never creates or
# deletes one.
function set_memos_users() {
  users=(administrator user user2);
  local user ;
  for user in "${users[@]}" ; do
    printf -v "user_${user}_name" '%s' "${user}" ;
    printf -v "user_${user}_mail" '%s' "${user}@example.com" ;
    printf -v "user_${user}_password" '%s' 'dD.123123ddd' ;
    printf -v "user_${user}_fullname" '%s' "${user^}" ;
    printf -v "user_${user}_role" '%s' 'USER' ;
  done
  user_administrator_role='ADMIN' ;
  user_user2_fullname='User Two' ;
}

# Is this folder a Memos project? The builder leaves .ddev/config.memos.yaml in it.
function memos_is_project() {
  [ -f "${1}/.ddev/config.memos.yaml" ] ;
}

# Was the site script of the step pack added (--install)? It is bin/site.mjs.
function memos_is_installed() {
  [ -f "${1}/bin/site.mjs" ] ;
}

# Go to the project a tool was asked about, or say why not.
function memos_enter_project() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}";
  if [ ! -d "${project_path}" ] ; then
    echo "No project ${PROJECT_NAME} in ${WORKSPACE_ROOT}/${doc_name}." ;
    return 1 ;
  fi
  if ! memos_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not a Memos project (it has no .ddev/config.memos.yaml)." ;
    return 1 ;
  fi
  cd "${project_path}" || return 1 ;
}

# What the container tool is told about the app: the router sends the project's address to the app
# on port 5230, which the web container runs as a daemon. The web container is capped at 1 GB (the
# app itself takes about 60 MB).
function memos_write_ddev_config() {
  local project_path="$1" release="$2";
  mkdir -p "${project_path}/.ddev" || return 1 ;
  cat > "${project_path}/.ddev/config.memos.yaml" <<YAMLEOF
# Memos in this project. Written by the Memos builder of the workspace; build again rather than
# editing by hand. The web container serves no files of its own: the router sends ports 80 and 443
# of the project's address to the app on port ${MEMOS_PORT}, which the web container runs as a daemon.
web_extra_exposed_ports:
  - name: memos
    container_port: ${MEMOS_PORT}
    http_port: 80
    https_port: 443
web_extra_daemons:
  - name: memos
    command: "bash /var/www/html/.ddev/memos-serve.sh"
    directory: /var/www/html
web_environment:
  - MEMOS_RELEASE=${release}
YAMLEOF
  cat > "${project_path}/.ddev/docker-compose.memos-memory.yaml" <<'YAMLEOF'
# A memory cap, so a build on a shared machine never takes more than its share.
# Written by the Memos builder of the workspace.
services:
  web:
    mem_limit: 1g
YAMLEOF
  cat > "${project_path}/.ddev/memos-serve.sh" <<'SHEOF'
#!/usr/bin/env bash
# Serves the app on port 5230, with its data in data/ (SQLite). It waits for the binary rather than
# fail. Written by the Memos builder of the workspace.
cd /var/www/html && [ -x bin/memos ] || { sleep 5; exit 1; }
mkdir -p data
exec bin/memos --addr 0.0.0.0 --port 5230 --data /var/www/html/data --instance-url "https://${DDEV_HOSTNAME%%,*}"
SHEOF
  chmod +x "${project_path}/.ddev/memos-serve.sh" ;
}

# A command in the web container, with stdin closed: an open stdin pipe keeps some tools waiting for
# input when a builder runs in the background.
function memos_exec() {
  ddev exec "$*" < /dev/null ;
}

# The release of the app in the project.
function memos_release() {
  memos_exec 'cd /var/www/html && bin/memos --version' 2>/dev/null | awk '{print $NF}' | tr -d '\r' ;
}

# Start the app again.
function memos_restart() {
  ddev exec "supervisorctl restart webextradaemons:memos >/dev/null 2>&1; true" < /dev/null ;
}

# Wait until the app answers on its own port.
function memos_wait() {
  local attempt ;
  for attempt in $(seq 1 90) ; do
    if ddev exec "curl -fsS -o /dev/null http://127.0.0.1:${MEMOS_PORT}/api/instance/profile" < /dev/null > /dev/null 2>&1 ; then
      return 0 ;
    fi
    sleep 2 ;
  done
  echo "The app did not answer; the last lines of the web container:" ;
  ddev logs -s web --tail 40 < /dev/null 2>&1 | tail -40 ;
  return 1 ;
}

# The release binary for the container's architecture, checked against the release's own checksums.
function memos_fetch_binary() {
  local release="$1" ;
  memos_exec "set -e; mkdir -p /var/www/html/bin; cd /var/www/html/bin; case \"\$(uname -m)\" in x86_64) arch=amd64 ;; aarch64) arch=arm64 ;; *) echo \"No release for \$(uname -m)\" >&2; exit 1 ;; esac; \
tgz=memos_${release}_linux_\${arch}.tar.gz; base=https://github.com/usememos/memos/releases/download/${release}; \
curl -fsSL -o \"\$tgz\" \"\$base/\$tgz\"; curl -fsSL -o checksums.txt \"\$base/checksums.txt\"; \
grep \" \$tgz\$\" checksums.txt | sha256sum -c - >/dev/null; tar xzf \"\$tgz\" memos; rm -f \"\$tgz\" checksums.txt; chmod +x memos" ;
}

# The site script of the step pack (its site/ folder) into .webship-test-app/ of the project: from the
# tarball or folder MEMOS_STEPS_SOURCE names, else from npm at the release line of this plugin
# (npm runs in the web container).
function memos_fetch_test_app() {
  local project_path="$1" dir="$1/.webship-test-app" ;
  rm -rf "${dir}" && mkdir -p "${dir}" || return 1 ;
  if [ -n "${MEMOS_STEPS_SOURCE:-}" ] && [ -d "${MEMOS_STEPS_SOURCE}/site" ] ; then
    cp -a "${MEMOS_STEPS_SOURCE}/site/." "${dir}/" || return 1 ;
  elif [ -n "${MEMOS_STEPS_SOURCE:-}" ] && [ -f "${MEMOS_STEPS_SOURCE}" ] ; then
    tar -xzf "${MEMOS_STEPS_SOURCE}" -C "${dir}" --strip-components=2 package/site || return 1 ;
  else
    ddev exec "cd /tmp && rm -f webship-js-memos-steps-*.tgz && npm pack --silent '${MEMOS_STEPS_PACKAGE}@${MEMOS_STEPS_VERSION}' > /dev/null && tar -xzf webship-js-memos-steps-*.tgz -C /var/www/html/.webship-test-app --strip-components=2 package/site && rm -f webship-js-memos-steps-*.tgz" < /dev/null || return 1 ;
  fi
  [ -f "${dir}/bin/site.mjs" ] || { echo "The site folder of ${MEMOS_STEPS_PACKAGE} has no bin/site.mjs." ; return 1 ; } ;
}

# Add the site script of the step pack (bin/site.mjs: the accounts and their notes, the counts, the
# tidy-up).
function memos_add_test_app() {
  local project_path="$1" ;
  memos_fetch_test_app "${project_path}" || { echo "The site script could not be fetched from ${MEMOS_STEPS_PACKAGE}." ; return 1 ; } ;
  mkdir -p "${project_path}/bin" || return 1 ;
  cp "${project_path}/.webship-test-app/bin/site.mjs" "${project_path}/bin/site.mjs" || return 1 ;
  rm -rf "${project_path}/.webship-test-app" ;
}

# Build a Memos app from nothing: the container, the release binary, and with --install the site
# script of the step pack, served (with its accounts and their notes when asked for).
function memos_build() {
  trim_project_name ;
  local release="${MEMOS_VERSION:-${MEMOS_DEFAULT_RELEASE}}" ;
  if ! [[ "${release}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] ; then
    echo "--memos-version takes a release of the app such as ${MEMOS_DEFAULT_RELEASE}, not \"${release}\"." ;
    exit 1 ;
  fi
  if ! [[ "${PROJECT_NAME}" =~ ^[a-z0-9]([a-z0-9-]*[a-z0-9])?$ ]] ; then
    echo "The project name \"${PROJECT_NAME}\" must be small letters, digits and dashes: it is the host name of the app." ;
    exit 1 ;
  fi
  if [ "${ADD_USERS}" == 'yes' ] && [ "${INSTALL}" != 'yes' ] ; then
    echo "--add-users needs --install: the accounts are written by the site script of the step pack." ;
    exit 1 ;
  fi
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" ;

  cd ${WORKSPACE_ROOT}/${doc_name} || exit 1 ;

  drop_database ;
  rm -rf "${PROJECT_NAME}" ;
  mkdir -p "${PROJECT_NAME}" ;
  cd "${project_path}" || exit 1 ;

  # A generic web server with no database container: the app keeps its data in a SQLite file of its own.
  ddev config --project-type=generic --webserver-type=generic --docroot="" --project-name=${PROJECT_NAME} \
    --omit-containers=db --nodejs-version=$(ddev_nodejs_version) < /dev/null || exit 1 ;
  memos_write_ddev_config "${project_path}" "${release}" || exit 1 ;
  mkdir -p bin data ;
  if [ "${INSTALL}" == 'yes' ] ; then
    memos_add_test_app "${project_path}" || exit 1 ;
  fi
  ddev_up start -y || exit 1 ;

  echo "Fetching the app's release ${release} (checked against the release's checksums)." ;
  memos_fetch_binary "${release}" || { echo "The release ${release} could not be fetched." ; exit 1 ; } ;
  memos_restart ;
  memos_wait || exit 1 ;

  if [ "${INSTALL}" == 'yes' ] ; then
    if [ "${ADD_USERS}" == 'yes' ] ; then
      set_memos_users ;
      add_memos_users || exit 1 ;
      cd "${project_path}" || exit 1 ;
    fi
    echo "${doc_name} ${PROJECT_NAME} has been built and is served: Memos $(memos_release), the site script of ${MEMOS_STEPS_PACKAGE}." ;
  else
    echo "${doc_name} ${PROJECT_NAME} has been built and is served: Memos $(memos_release), as it comes (its first visitor makes the administrator on the app's own page)." ;
  fi
  echo "Go to https://${PROJECT_NAME}.ddev.site" ;

  if [ "${LAUNCH}" == 'yes' ] ; then
    ddev launch ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name};
}

# Run the site script with a file only its owner may read (the password and the accounts; the script
# deletes it), so the password never goes on a command line. $1 is accounts add, accounts remove,
# counts or tidy.
function memos_site_script() {
  local command="$1" user n f g list="" first p ;
  for user in "${users[@]}" ; do
    n="user_${user}_name"; f="user_${user}_fullname"; g="user_${user}_role";
    list="${list:+${list},}{\"handle\":\"${!n}\",\"name\":\"${!f}\",\"role\":\"${!g:-USER}\"}" ;
  done
  first="${users[0]}" ; p="user_${first}_password" ;
  local password_json ;
  password_json="$(printf '%s' "${!p}" | python3 -c 'import json,sys; print(json.dumps(sys.stdin.read()))')" ;
  (umask 077 ; printf '{"password":%s,"accounts":[%s]}\n' "${password_json}" "${list}" > .ddev/memos-accounts.json) || return 1 ;
  memos_exec "cd /var/www/html && node --no-warnings bin/site.mjs ${command} .ddev/memos-accounts.json" ;
  local rc=$? ;
  rm -f .ddev/memos-accounts.json ;
  return ${rc} ;
}

# Write the default accounts and their made-up notes into the app; an account that is there already
# gets its password back. The app must have the site script (--install).
function add_memos_users() {
  memos_enter_project || return 1 ;
  if ! memos_is_installed . ; then
    echo "${doc_name}/${PROJECT_NAME} was built without --install: it has no site script, so no accounts." ;
    cd ${WORKSPACE_ROOT}/${doc_name}; return 1 ;
  fi
  local user n g ;
  for user in "${users[@]}" ; do
    n="user_${user}_name"; g="user_${user}_role";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!n}";
    echo "           Role: ${!g:-USER}";
    echo " ================================================================= ";
  done
  echo "The password is the workspace's shared test password." ;
  memos_site_script 'accounts add' ;
  local rc=$? ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${rc} ;
}

# Remove the default accounts from the app (the first administrator stays: the instance needs one).
function cancel_memos_users() {
  memos_enter_project || return 1 ;
  if ! memos_is_installed . ; then
    echo "${doc_name}/${PROJECT_NAME} was built without --install: it has no site script, so no accounts." ;
    cd ${WORKSPACE_ROOT}/${doc_name}; return 1 ;
  fi
  memos_site_script 'accounts remove' ;
  local rc=$? ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${rc} ;
}

# What the app holds, one line each: the accounts, each account's notes, comments, archived and pinned
# notes and reactions, its default visibility, the instance's sign-up and access settings.
function memos_counts() {
  set_memos_users ;
  memos_site_script 'counts' ;
}

# What cmd-tools-memos-cli.sh does: the first of --memos, --restart, --logs, --counts,
# --tidy, --add-users, --cancel-users that was asked for; with none of them, what the app is.
function memos_cli_tool() {
  trim_project_name ;
  memos_enter_project || exit 1 ;

  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    ddev start -y < /dev/null || exit 1 ;
  fi

  if [ ! "${MEMOS}" == '_none_' ] ; then
    # Unquoted on purpose: --memos "config plan" is a command and its arguments. The data folder is
    # added to the commands that read the instance (config plan, apply, state).
    local data_flag='' ;
    case "${MEMOS}" in config\ plan*|config\ apply*|config\ state*) data_flag=' --data /var/www/html/data' ;; esac
    memos_exec "cd /var/www/html && bin/memos ${MEMOS}${data_flag}" ;
    exit $? ;
  fi

  if [ "${RESTART}" == 'yes' ] ; then
    memos_restart ;
    memos_wait || exit 1 ;
    echo "Memos $(memos_release): served again at https://${PROJECT_NAME}.ddev.site" ;
  elif [ "${LOGS}" == 'yes' ] ; then
    ddev logs -s web --tail 100 < /dev/null ;
  elif [ "${COUNTS}" == 'yes' ] ; then
    if ! memos_is_installed . ; then echo "${doc_name}/${PROJECT_NAME} was built without --install: it has no site script." ; exit 1 ; fi
    memos_counts || exit 1 ;
  elif [ "${TIDY}" == 'yes' ] ; then
    if ! memos_is_installed . ; then echo "${doc_name}/${PROJECT_NAME} was built without --install: it has no site script." ; exit 1 ; fi
    set_memos_users ;
    memos_site_script 'tidy' || exit 1 ;
  elif [ "${ADD_USERS}" == 'yes' ] ; then
    set_memos_users ;
    add_memos_users || exit 1 ;
  elif [ "${CANCEL_USERS}" == 'yes' ] ; then
    set_memos_users ;
    cancel_memos_users || exit 1 ;
  else
    echo "${doc_name}/${PROJECT_NAME}: Memos $(memos_release) at https://${PROJECT_NAME}.ddev.site" ;
    echo "" ;
    if memos_is_installed . ; then echo "Site script: ${MEMOS_STEPS_PACKAGE}" ; else echo "Site script: none (the app as it comes)" ; fi
    echo "Served: $(ddev exec "curl -fsS -o /dev/null http://127.0.0.1:${MEMOS_PORT}/api/instance/profile" < /dev/null > /dev/null 2>&1 && echo 'answering' || echo 'not answering: serve it again with --restart')" ;
    if memos_is_installed . && ls data/*.db > /dev/null 2>&1 ; then
      echo "Holds:" ;
      memos_counts ;
    fi
  fi
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The step pack in the testing stack of a Memos project. The core's testing_configure calls this in
# the project folder once webship-js is scaffolded and before the dependencies are installed; for a
# project that is not Memos it changes nothing.
#
# It adds the pack to package.json, lists its step definitions in cucumber.js after webship-js's own,
# gives cucumber.js the tags that keep the pack's assertions that must fail out of a normal run, the
# console noise the app makes that is not a fault (named there), the manager account, and the users
# registry of the default accounts (a handle a scenario reads, mapped to a username), and writes a
# first feature when the project has none of its own. Every part is skipped when it is already there,
# so a second run adds what the first missed and never resets a suite.
function testing_configure_memos() {
  local project_path="$1";
  memos_is_project "${project_path}" || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  Memos: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi

  echo "Adding the Memos step pack (${MEMOS_STEPS_PACKAGE} ${MEMOS_STEPS_VERSION}).";
  set_memos_users ;
  local registry="" user user_password user_role ;
  for user in "${users[@]}" ; do
    user_password="user_${user}_password"; user_role="user_${user}_role";
    registry="${registry}${user}|${!user_role}|${!user_password}"$'\n' ;
  done

  local site_name ;
  site_name="$(sed -n 's/^name:[[:space:]]*"\{0,1\}\([A-Za-z0-9._-]*\)"\{0,1\}[[:space:]]*$/\1/p' "${project_path}/.ddev/config.yaml" | head -n 1)" ;

  python3 - "${project_path}" "${MEMOS_STEPS_PACKAGE}" "${MEMOS_STEPS_VERSION}" 'CMS' "${registry}" "https://${site_name:-${PROJECT_NAME}}.ddev.site" <<'PYEOF' || return 1
import json, re, sys

project, pack, version, prefix, registry, address = sys.argv[1:7]

# package.json: the pack as a dev dependency, at the release line this plugin was proven on.
pkg_file = project + '/package.json'
pkg = json.load(open(pkg_file))
if pack not in pkg.get('dependencies', {}) and pack not in pkg.get('devDependencies', {}):
    pkg.setdefault('devDependencies', {})[pack] = version
    open(pkg_file, 'w').write(json.dumps(pkg, indent=4) + '\n')
    print('  package.json: %s %s' % (pack, version))

cucumber_file = project + '/cucumber.js'
src = open(cucumber_file).read()
before = src

if ('node_modules/%s/' % pack) not in src:
    line = "'node_modules/%s/tests/step-definitions/**/*.js'," % pack
    core = re.search(r"^([ \t]*)'node_modules/webship-js/tests/step-definitions/[^']*',.*$", src, re.M)
    opening = re.search(r"^([ \t]*)require:[ \t]*\[[ \t]*$", src, re.M)
    if core:
        src = src[:core.end()] + '\n' + core.group(1) + line + src[core.end():]
    elif opening:
        src = src[:opening.end()] + '\n' + opening.group(1) + '  ' + line + src[opening.end():]
    else:
        sys.exit("  cucumber.js has no require list this can add to. Add this line to it:\n    " + line)
    print('  cucumber.js: the step definitions of %s' % pack)

if not re.search(r"^[ \t]*tags:", src, re.M):
    default = re.search(r"^([ \t]*)default:[ \t]*\{[ \t]*$", src, re.M)
    if default:
        pad = default.group(1) + '  '
        block = [
            pad + "// The pack's assertions that must fail are no part of a normal run.",
            pad + "tags: process.env.CUCUMBER_TAGS || 'not @wip and not @must-fail',",
        ]
        src = src[:default.end()] + '\n' + '\n'.join(block) + src[default.end():]
        print('  cucumber.js: the tags that keep the assertions that must fail out of a normal run')

world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
if not world:
    sys.exit("  cucumber.js has no worldParameters block to add the users registry to.")
pad = world.group(1) + '  '
additions = []
js = re.search(r"^([ \t]*)javascript:[ \t]*\{", src, re.M)
if js and 'status of 401' not in src:
    src = src[:js.end()] + " ignore: 'status of 401|ConnectError: \\\\[(unauthenticated|invalid_argument|already_exists)\\\\]'," + src[js.end():]
    print("  cucumber.js: the console noise of the app left out (a page without a session asks who is signed in: 401)")
if not re.search(r"^[ \t]*manager:", src, re.M):
    additions += [
        pad + "// The administrator that puts the instance's settings back after a scenario changed them.",
        pad + "manager: 'administrator',",
    ]
if not re.search(r"^[ \t]*users:[ \t]*\{", src, re.M):
    rows = [r.split('|') for r in registry.splitlines() if r.strip()]
    additions += [
        pad + "// The users registry: a handle a scenario reads, mapped to an account of the app",
        pad + "// (the default accounts: cmd-tools-memos-cli.sh --add-users). Override one with %s_<HANDLE>_USERNAME and _PASSWORD." % prefix,
        pad + "users: {",
    ]
    for handle, role, password in rows:
        env = '%s_%s' % (prefix, handle.upper())
        additions.append(pad + "  %s: { username: process.env.%s_USERNAME || '%s', password: process.env.%s_PASSWORD || '%s' }," % (handle, env, handle, env, password))
    additions.append(pad + "},")
    print('  cucumber.js: the users registry (%s)' % ', '.join(r[0] for r in rows))
if additions:
    src = src[:world.end()] + '\n' + '\n'.join(additions) + src[world.end():]

# The address the suite opens when LAUNCH_URL is not set: the placeholder of the scaffold becomes the site's.
placeholder = "process.env.LAUNCH_URL || 'http://localhost:8080'"
if placeholder in src:
    src = src.replace(placeholder, "process.env.LAUNCH_URL || '%s'" % address)
    print('  cucumber.js: the address of the site (%s)' % address)

if src != before:
    open(cucumber_file, 'w').write(src)
PYEOF

  # A first feature, when the project has none for the app yet.
  local feature="${WORKSPACE_SCRIPTS}/plugins/memos/site.feature" ;
  if [ -f "${feature}" ] && [ ! -f "${project_path}/tests/features/site.feature" ] ; then
    mkdir -p "${project_path}/tests/features" && cp "${feature}" "${project_path}/tests/features/site.feature" \
      && echo "  tests/features/site.feature: a first feature for signing in, a note of the scenario's own, and what another account may read" ;
  fi

  # The scenarios sign in as the default accounts: make sure an app with the site script has them.
  if memos_is_installed "${project_path}" ; then
    if ( cd "${project_path}" && memos_site_script 'accounts add' > /dev/null 2>&1 ) ; then
      echo "  the default accounts are in the app (${users[*]})" ;
    else
      echo "  the default accounts could not be written: add them with cmd-tools-memos-cli.sh ${PROJECT_NAME:-<name>} --add-users" ;
    fi
  else
    echo "  the app was built without --install: it has no site script, and the step pack's scenarios need its accounts" ;
  fi
}
