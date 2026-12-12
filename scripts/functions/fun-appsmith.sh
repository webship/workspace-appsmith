#!/usr/bin/env bash

# Appsmith for the Webship Workspace: build a site of the low-code app builder (its Community Edition, from the
# official image), make its default accounts, its workspace and its test app through its own API, run its own CLI
# (appsmithctl), and wire its step pack into the testing setup.
#
# Placed by `plugins.sh --install appsmith` in core/scripts/plugins/appsmith/functions/, where bootstrap sources it
# after the core's own functions. Everything runs in containers (DDEV by default), never on the host: the official
# image `appsmith/appsmith-ce` runs as a service of the project (its server, its databases and its editor in one
# container, capped at 3 GB), and the project's web server passes every request on to it. Telemetry is off, its mail
# goes to the project's mail catcher. No public domain, no hosted service, no account anywhere.
#
# DDEV has no project type for Appsmith, so a site of this plugin is a generic project that the plugin claims with a
# file of its own (.ddev/config.appsmith.yaml, written by the builder: the address of the service for the web
# container, the release, whether it was installed), and four names are the ones the core's tools look for:
#   set_appsmith_users          the default accounts                              (cmd-tools-add-users.sh <project> appsmith)
#   add_appsmith_users          make them through the site's own API              (the same tool, and --add-users of the builder)
#   cancel_appsmith_users       take them out of the workspace again              (cmd-tools-cancel-users.sh <project> appsmith)
#   testing_configure_appsmith  the step pack in the testing stack                (cmd-tools-testing.sh <project>)

# The step pack an Appsmith site is tested with, and the release line it is required at.
readonly APPSMITH_STEPS_PACKAGE='@webship-js/appsmith-steps';
readonly APPSMITH_STEPS_VERSION='^2.0.0';

# The release of the official image the builder makes a site at when none is asked for (the current one), where the
# project lives in the web container, the address of the site's service for the web container, and the memory cap of
# that service.
readonly APPSMITH_DEFAULT_VERSION='v2.8.1';
readonly APPSMITH_ROOT='/var/www/html';
readonly APPSMITH_SERVICE='http://appsmith';
readonly APPSMITH_MEMORY='3g';

# The default accounts, the ones a scenario logs in as: each signs in with its email address. Accounts are
# configuration: administrator is the site's first account (its instance administrator), developer and viewer sign up
# through the site's own form; each is a member of the workspace "Webship" in the role below. A test suite never
# creates or deletes one.
function set_appsmith_users() {
  users=(administrator developer viewer);
  local user ;
  for user in "${users[@]}" ; do
    printf -v "user_${user}_name" '%s' "${user}" ;
    printf -v "user_${user}_mail" '%s' "${user}@example.com" ;
    printf -v "user_${user}_password" '%s' 'dD.123123ddd' ;
  done
  user_administrator_role='Administrator' ;
  user_developer_role='Developer' ;
  user_viewer_role='App Viewer' ;
}

# Is this folder an Appsmith site of this plugin? The builder leaves .ddev/config.appsmith.yaml in it.
function appsmith_is_project() {
  [ -f "$1/.ddev/config.appsmith.yaml" ] ;
}

# Go to the project a tool was asked about, or say why not.
function appsmith_enter_project() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}";
  if [ ! -d "${project_path}" ] ; then
    echo "No project ${PROJECT_NAME} in ${WORKSPACE_ROOT}/${doc_name}." ;
    return 1 ;
  fi
  if ! appsmith_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not an Appsmith site of this plugin (it has no .ddev/config.appsmith.yaml)." ;
    return 1 ;
  fi
  cd "${project_path}" || return 1 ;
}

# Was the site of a project installed (built with --install: its first account made)?
function appsmith_is_installed() {
  grep -q '^  - APPSMITH_INSTALLED=true$' "${1:-.}/.ddev/config.appsmith.yaml" 2>/dev/null ;
}

# What the container tool is told about the site. The site runs as a service of the project from the official image,
# capped in memory, with its data in a volume of the project, telemetry off, and its mail sent to the project's mail
# catcher; the project's web server passes every request on to it, with the upgrade its live connections need.
# .ddev/config.appsmith.yaml is also the plugin's claim on the project: it tells the web container where the service
# answers and which release it runs.
function appsmith_write_ddev_config() {
  local project_path="$1" version="$2" base_url="$3" install="$4" ;
  mkdir -p "${project_path}/.ddev/nginx_full" || return 1 ;
  cat > "${project_path}/.ddev/config.appsmith.yaml" <<YAMLEOF
# Appsmith in this project, and the claim of the workspace's Appsmith plugin on it. Written by the Appsmith builder of
# the workspace; build again rather than editing by hand. The site is the appsmith service
# (.ddev/docker-compose.appsmith.yaml); the web container passes every request on to it
# (.ddev/nginx_full/nginx-site.conf) and reads where it answers here.
web_environment:
  - APPSMITH_SERVICE=${APPSMITH_SERVICE}
  - APPSMITH_VERSION=${version}
  - APPSMITH_URL=${base_url}
  - APPSMITH_INSTALLED=${install}
YAMLEOF
  cat > "${project_path}/.ddev/docker-compose.appsmith.yaml" <<YAMLEOF
## The app builder of this project (its Community Edition, ${version}), as a service. The project's web server passes
## every request on to it. It keeps its data in a volume of the project and sends its mail to the project's mail
## catcher. Written by the Appsmith builder of the workspace; build again rather than editing by hand.
services:
  appsmith:
    container_name: ddev-\${DDEV_SITENAME}-appsmith
    image: appsmith/appsmith-ce:${version}
    restart: "no"
    mem_limit: ${APPSMITH_MEMORY}
    labels:
      com.ddev.site-name: \${DDEV_SITENAME}
      com.ddev.approot: \${DDEV_APPROOT}
    environment:
      - APPSMITH_BASE_URL=${base_url}
      - APPSMITH_DISABLE_TELEMETRY=true
      - APPSMITH_DISABLE_INTERCOM=true
      - APPSMITH_MAIL_ENABLED=true
      - APPSMITH_MAIL_HOST=web
      - APPSMITH_MAIL_PORT=1025
      - APPSMITH_MAIL_FROM=appsmith@example.com
      - APPSMITH_REPLY_TO=appsmith@example.com
      - APPSMITH_MAIL_SMTP_AUTH=false
      - APPSMITH_MAIL_SMTP_TLS_ENABLED=false
    expose:
      - "80"
    volumes:
      - appsmith-stacks:/appsmith-stacks
volumes:
  appsmith-stacks:
    name: ddev-\${DDEV_SITENAME}-appsmith-stacks
YAMLEOF
  cat > "${project_path}/.ddev/nginx_full/nginx-site.conf" <<'NGINXEOF'
# The whole site is the app builder's container (the appsmith service); the web server only passes requests on, with
# the upgrade its live connections (websockets) need. Written by the Appsmith builder of the workspace.
map $http_upgrade $connection_upgrade {
    default upgrade;
    '' close;
}
server {
    listen 80 default_server;
    listen 443 ssl default_server;
    ssl_certificate /etc/ssl/certs/master.crt;
    ssl_certificate_key /etc/ssl/certs/master.key;
    client_max_body_size 150m;
    location / {
        proxy_pass http://appsmith:80;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection $connection_upgrade;
        proxy_set_header X-Forwarded-Host $host;
        proxy_set_header X-Forwarded-Proto $http_x_forwarded_proto;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_read_timeout 300s;
        proxy_buffering off;
    }
}
NGINXEOF
}

# The site's own address, as the project's claim says it.
function appsmith_base_url() {
  sed -n 's/^  - APPSMITH_URL=//p' "${1:-.}/.ddev/config.appsmith.yaml" ;
}

# Wait until the site answers its health check (all its services up) and its API answers who is signed in (its
# database ready: the health check can pass a moment before), from inside the web container.
function appsmith_wait() {
  local attempt ;
  for attempt in $(seq 1 180) ; do
    if ddev exec "curl -fsS ${APPSMITH_SERVICE}/api/v1/health" < /dev/null 2>/dev/null | grep -q '"success":true' \
      && ddev exec "curl -fsS -o /dev/null ${APPSMITH_SERVICE}/api/v1/users/me" < /dev/null > /dev/null 2>&1 ; then
      return 0 ;
    fi
    sleep 3 ;
  done
  echo "The site did not come up; the end of its log:" ;
  ddev logs -s appsmith --tail 60 < /dev/null 2>/dev/null ;
  return 1 ;
}

# The site's own API, by the site script run in the web container through the project's address (the web container
# answers it itself): `setup`, `accounts`, `cancel`, `counts` or `tidy`. The password goes on standard input, never on
# a command line. The test app's file goes beside the script.
function appsmith_site_api() {
  local command="$1" base_url password ;
  base_url="$(appsmith_base_url .)" ;
  local plugin="${WORKSPACE_SCRIPTS}/plugins/appsmith" ;
  if [ ! -f "${plugin}/appsmith-site.py" ] || [ ! -f "${plugin}/webship-orders.json" ] ; then
    echo "appsmith-site.py and webship-orders.json are not in ${plugin}: install the plugin (plugins.sh --install appsmith)." ;
    return 1 ;
  fi
  cp "${plugin}/appsmith-site.py" "${plugin}/webship-orders.json" .ddev/ || return 1 ;
  set_appsmith_users ;
  password="user_administrator_password" ;
  printf '%s\n' "${!password}" | ddev exec "python3 ${APPSMITH_ROOT}/.ddev/appsmith-site.py ${command} ${base_url}" ;
}

# The release the site runs, as its container says it.
function appsmith_versions() {
  local version ;
  version="$(ddev exec -s appsmith "cat /opt/appsmith/info.json" < /dev/null 2>/dev/null | python3 -c 'import json,sys; print(json.load(sys.stdin).get("githubRef","").split("/")[-1])' 2>/dev/null)" ;
  echo "Appsmith Community Edition ${version:-$(sed -n 's/^  - APPSMITH_VERSION=//p' .ddev/config.appsmith.yaml)}" ;
}

# Build an Appsmith site from nothing: the project, the official image as its service; with --install the first account
# (the instance's administrator), with --add-users the other default accounts, the workspace "Webship" with each
# account in its role, and the test app "Webship Orders", deployed.
function appsmith_build() {
  trim_project_name ;
  local base_url="https://${PROJECT_NAME}.ddev.site" ;
  local version="${APPSMITH_VERSION:-${APPSMITH_DEFAULT_VERSION}}" ;
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" ;
  local install='false' ;

  if ! [[ "${version}" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] ; then
    echo "--appsmith-version takes a release tag of the official image such as ${APPSMITH_DEFAULT_VERSION} (the default), not ${version}. Nothing was changed." ;
    exit 1 ;
  fi
  if [ "${ADD_USERS}" == 'yes' ] && [ "${INSTALL}" != 'yes' ] ; then
    echo "--add-users needs --install: the default accounts are made once the site has its first account." ;
    exit 1 ;
  fi
  if [ ${#PROJECT_NAME} -gt 40 ] || ! [[ "${PROJECT_NAME}" =~ ^[a-z0-9][a-z0-9-]*$ ]] ; then
    echo "The project name ${PROJECT_NAME} must be small letters, digits and dashes (its address and its container take it). Nothing was changed." ;
    exit 1 ;
  fi
  [ "${INSTALL}" == 'yes' ] && install='true' ;

  cd ${WORKSPACE_ROOT}/${doc_name} || exit 1 ;

  # A project of the same name goes first, with its containers and volumes.
  drop_database ;
  rm -rf "${PROJECT_NAME}" ;
  mkdir -p "${PROJECT_NAME}/public" ;
  cd "${project_path}" || exit 1 ;

  # A generic project whose web server passes every request on to the site's service: no database of the container
  # tool's own (the site keeps its data in its own databases, in a volume of the project), the Node.js of the
  # workspace rule for a test suite run in the web container.
  ddev config --project-type=generic --webserver-type=nginx-fpm --docroot=public --project-name=${PROJECT_NAME} \
    --omit-containers=db --nodejs-version=$(ddev_nodejs_version) < /dev/null || exit 1 ;
  appsmith_write_ddev_config "${project_path}" "${version}" "${base_url}" "${install}" || exit 1 ;

  echo "Starting the project: the official image (appsmith/appsmith-ce:${version}) is about 2.5 GB on disk the first time." ;
  ddev_up start -y < /dev/null || exit 1 ;
  echo "Waiting for the site: its server, databases and editor start in its container." ;
  appsmith_wait || exit 1 ;

  if [ "${INSTALL}" == 'yes' ] ; then
    echo "Making the first account (the instance's administrator) through the site's setup form." ;
    appsmith_site_api setup || { echo "The first account could not be made." ; exit 1 ; } ;
  fi
  if [ "${ADD_USERS}" == 'yes' ] ; then
    echo "Making the default accounts, the workspace and the test app through the site's API." ;
    appsmith_site_api accounts || { echo "The default accounts could not be made." ; exit 1 ; } ;
  fi

  echo "${doc_name} ${PROJECT_NAME} has been built: $(appsmith_versions), at ${base_url}." ;
  if [ "${INSTALL}" == 'yes' ] && [ "${ADD_USERS}" == 'yes' ] ; then
    echo "The default accounts: administrator (the instance's administrator), developer (Developer of Webship), viewer (App Viewer of Webship), each @example.com with the workspace's shared password; the test app: Webship Orders." ;
  elif [ "${INSTALL}" == 'yes' ] ; then
    echo "The first account: administrator@example.com with the workspace's shared password; add the others with cmd-tools-appsmith-cli.sh ${PROJECT_NAME} --add-users." ;
  else
    echo "The site as it comes (built without --install): open ${base_url} to make its first account in the browser." ;
  fi
  users=() ;

  if [ "${LAUNCH}" == 'yes' ] ; then
    ddev launch "${base_url}" ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name};
}

# Make the default accounts through the site's own sign-up form and API (an account that is there already keeps its
# password; its role in the workspace is put back), with the workspace "Webship" and the test app "Webship Orders".
function add_appsmith_users() {
  appsmith_enter_project || return 1 ;
  if ! appsmith_is_installed ; then
    echo "${PROJECT_NAME} has no first account (it was built without --install): build it again with --install." ;
    cd ${WORKSPACE_ROOT}/${doc_name}; return 1 ;
  fi
  local user user_name user_mail user_password user_role ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_mail="user_${user}_mail"; user_password="user_${user}_password"; user_role="user_${user}_role";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo "      User mail: ${!user_mail}";
    echo "  User password: ${!user_password}";
    echo "      User role: ${!user_role}";
    echo " ================================================================= ";
  done
  local status=0 ;
  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    ddev start -y < /dev/null || status=1 ;
  fi
  appsmith_wait > /dev/null && appsmith_site_api accounts || status=1 ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${status} ;
}

# Take the default accounts developer and viewer out of the workspace "Webship" through the site's API. The site has
# no way to delete an account: they stay, with no workspace of the suite's; the first account stays the administrator.
function cancel_appsmith_users() {
  appsmith_enter_project || return 1 ;
  if ! appsmith_is_installed ; then
    echo "${PROJECT_NAME} has no first account (it was built without --install)." ;
    cd ${WORKSPACE_ROOT}/${doc_name}; return 1 ;
  fi
  local user user_name ;
  for user in "${users[@]}" ; do
    [ "${user}" == 'administrator' ] && continue ;
    user_name="user_${user}_name";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo " ================================================================= ";
  done
  local status=0 ;
  appsmith_site_api cancel || status=1 ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${status} ;
}

# What cmd-tools-appsmith-cli.sh does: the first of --appsmithctl, --restart, --logs, --counts, --tidy, --add-users,
# --cancel-users that was asked for; with none of them, what the site is.
function appsmith_cli_tool() {
  trim_project_name ;
  appsmith_enter_project || exit 1 ;

  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    ddev start -y < /dev/null || exit 1 ;
  fi

  if [ ! "${APPSMITHCTL}" == '_none_' ] ; then
    ddev exec -s appsmith "appsmithctl ${APPSMITHCTL}" < /dev/null ;
    exit $? ;
  fi

  if [ "${RESTART}" == 'yes' ] ; then
    ddev restart < /dev/null > /dev/null && appsmith_wait || exit 1 ;
    echo "${PROJECT_NAME} is running again: $(appsmith_versions)." ;
  elif [ "${LOGS}" == 'yes' ] ; then
    ddev logs -s appsmith --tail 200 < /dev/null | grep -v 'http.log.access' ;
  elif [ "${COUNTS}" == 'yes' ] ; then
    appsmith_site_api counts ;
  elif [ "${TIDY}" == 'yes' ] ; then
    appsmith_site_api tidy ;
  elif [ "${ADD_USERS}" == 'yes' ] ; then
    set_appsmith_users ;
    add_appsmith_users ;
  elif [ "${CANCEL_USERS}" == 'yes' ] ; then
    set_appsmith_users ;
    cancel_appsmith_users ;
  else
    echo "${doc_name}/${PROJECT_NAME}: $(appsmith_versions)" ;
    echo "  the site:  $(appsmith_base_url .)" ;
    echo "  its mail:  https://${PROJECT_NAME}.ddev.site:8026" ;
    if appsmith_is_installed ; then
      echo "Accounts (each @example.com, the workspace's shared password):" ;
      echo "  administrator (the instance's administrator), developer (Developer of Webship), viewer (App Viewer of Webship)" ;
      echo "  (cmd-tools-appsmith-cli.sh ${PROJECT_NAME} --counts says what the site holds)" ;
    else
      echo "  the site as it comes (built without --install): no default accounts" ;
    fi
  fi
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The step pack in the testing stack of an Appsmith site. The core's testing_configure calls this in the project folder
# once webship-js is scaffolded and before the dependencies are installed; for a project that is not one of this
# plugin's it changes nothing.
#
# It adds the pack to package.json, lists its step definitions in cucumber.js after webship-js's own, gives cucumber.js
# the tags that keep the pack's assertions that must fail out of a normal run, the manager account of the clean-up and
# the workspace of the test app, the browser messages that are not the app's fault, and the users registry of the default accounts (a handle a scenario reads, mapped to
# an account), and writes a first feature when the project has none of its own. Every part is skipped when it is
# already there, so a second run adds what the first missed and never resets a suite.
function testing_configure_appsmith() {
  local project_path="$1";
  appsmith_is_project "${project_path}" || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  Appsmith: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi

  echo "Adding the Appsmith step pack (${APPSMITH_STEPS_PACKAGE} ${APPSMITH_STEPS_VERSION}).";
  set_appsmith_users ;
  local registry="" user user_mail user_password ;
  for user in "${users[@]}" ; do
    user_mail="user_${user}_mail"; user_password="user_${user}_password";
    registry="${registry}${user}|${!user_mail}|${!user_password}"$'\n' ;
  done

  local site_name ;
  site_name="$(sed -n 's/^name:[[:space:]]*"\{0,1\}\([A-Za-z0-9._-]*\)"\{0,1\}[[:space:]]*$/\1/p' "${project_path}/.ddev/config.yaml" | head -n 1)" ;

  python3 - "${project_path}" "${APPSMITH_STEPS_PACKAGE}" "${APPSMITH_STEPS_VERSION}" 'CMS' "${registry}" "https://${site_name:-${PROJECT_NAME}}.ddev.site" <<'PYEOF' || return 1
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
if not re.search(r"^[ \t]*manager:", src, re.M):
    additions += [
        pad + "// The account that removes what a scenario made (the apps and the workspaces it created), through the site's API.",
        pad + "manager: process.env.MANAGER || 'administrator',",
    ]
    print('  cucumber.js: the manager account of the clean-up')
if not re.search(r"^[ \t]*workspace:", src, re.M):
    additions += [
        pad + "// The workspace of the test app \"Webship Orders\" (cmd-tools-appsmith-cli.sh --add-users makes both).",
        pad + "workspace: process.env.WORKSPACE || 'Webship',",
    ]
if not re.search(r"^[ \t]*javascript:", src, re.M):
    additions += [
        pad + "// Not the app's fault, so left out: the bug-report script the site loads from outside logs a permissions-policy violation",
        pad + "// on every page, and the editor logs that a git branch is not set for an app with no git.",
        pad + "javascript: { mode: process.env.WEBSHIP_JS_ERROR_MODE || 'warn', levels: ['error'], ignore: 'Permissions policy violation: unload is not allowed|error setting the latest git branch', beforeScenario: false, afterScenario: true },",
    ]
if not re.search(r"^[ \t]*users:[ \t]*\{", src, re.M):
    rows = [r.split('|') for r in registry.splitlines() if r.strip()]
    additions += [
        pad + "// The users registry: a handle a scenario reads, mapped to an account of the site (the default accounts:",
        pad + "// cmd-tools-appsmith-cli.sh --add-users). Override one with %s_<HANDLE>_EMAIL and %s_<HANDLE>_PASSWORD." % (prefix, prefix),
        pad + "users: {",
    ]
    for handle, mail, password in rows:
        env = '%s_%s' % (prefix, handle.upper())
        additions.append(pad + "  %s: { email: process.env.%s_EMAIL || '%s', password: process.env.%s_PASSWORD || '%s' }," % (handle, env, mail, env, password))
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

  # A first feature, when the project has none for the site yet.
  local feature="${WORKSPACE_SCRIPTS}/plugins/appsmith/site.feature" ;
  if [ -f "${feature}" ] && [ ! -f "${project_path}/tests/features/site.feature" ] ; then
    mkdir -p "${project_path}/tests/features" && cp "${feature}" "${project_path}/tests/features/site.feature" \
      && echo "  tests/features/site.feature: a first feature for the sign-in, the accounts and the test app" ;
  fi

  # The scenarios log in as the default accounts and use the test app: make sure a site with its first account has
  # them, once it answers again (installing the webship-js add-on restarts the project, and the site with it).
  if appsmith_is_installed "${project_path}" ; then
    if ( cd "${project_path}" && appsmith_wait > /dev/null 2>&1 && appsmith_site_api accounts > /dev/null 2>&1 ) ; then
      echo "  the default accounts are in the site (${users[*]}), with the workspace Webship and the test app" ;
    else
      echo "  The default accounts could not be made: is the site running (ddev start in ${project_path})?" ;
    fi
  else
    echo "  ${PROJECT_NAME:-the site} has no first account (built without --install): the scenarios of tests/features/site.feature do not apply." ;
  fi
}
