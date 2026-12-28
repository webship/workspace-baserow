#!/usr/bin/env bash

# Baserow for the Webship Workspace: build a site of the no-code database (its open-source edition, from the official
# all-in-one image), make its default accounts and its test data through its own API, run its own CLI, and wire its step
# pack into the testing setup.
#
# Placed by `plugins.sh --install baserow` in core/scripts/plugins/baserow/functions/, where bootstrap sources it after
# the core's own functions. Everything runs in containers (DDEV by default), never on the host: the official all-in-one
# image `baserow/baserow` (its web front end, its API, its workers, its database and its cache) runs as a service of the
# project (capped at 2 GB), and the project's web server passes every request on to the site. No public domain, no
# hosted service, no licence key and no premium or enterprise feature.
#
# DDEV has no project type for Baserow, so a site of this plugin is a generic project that the plugin claims with a
# file of its own (.ddev/config.baserow.yaml, written by the builder: the address of the service for the web
# container, the release, whether it was installed), and four names are the ones the core's tools look for:
#   set_baserow_users          the default accounts                              (cmd-tools-add-users.sh <project> baserow)
#   add_baserow_users          make them through the site's own API              (the same tool, and --add-users of the builder)
#   cancel_baserow_users       delete them again                                 (cmd-tools-cancel-users.sh <project> baserow)
#   testing_configure_baserow  the step pack in the testing stack                (cmd-tools-testing.sh <project>)

# The step pack a Baserow site is tested with, and the release line it is required at.
readonly BASEROW_STEPS_PACKAGE='@webship-js/baserow-steps';
readonly BASEROW_STEPS_VERSION='^2.0.0';

# The release of the official image the builder makes a site at when none is asked for (the current one), where the
# project lives in the web container, the address of the site's service for the web container, and the memory caps.
readonly BASEROW_DEFAULT_VERSION='3.0.2';
readonly BASEROW_ROOT='/var/www/html';
readonly BASEROW_SERVICE='http://baserow';
readonly BASEROW_DEFAULT_MEMORY='2g';

# The default accounts, the ones a scenario logs in as: each signs in with its email address. Accounts are
# configuration, made through the site's API: administrator is the site's first account (staff, the admin of the
# workspace "Webship"), member a member of that workspace, non_member an account in no workspace. A test suite never
# creates or deletes one.
function set_baserow_users() {
  users=(administrator member non_member);
  local user ;
  for user in "${users[@]}" ; do
    printf -v "user_${user}_name" '%s' "${user}" ;
    printf -v "user_${user}_mail" '%s' "${user}@example.com" ;
    printf -v "user_${user}_password" '%s' 'dD.123123ddd' ;
  done
  user_administrator_role='Staff, Admin of Webship' ;
  user_member_role='Member of Webship' ;
  user_non_member_role='No workspace' ;
}

# Is this folder a Baserow site of this plugin? The builder leaves .ddev/config.baserow.yaml in it.
function baserow_is_project() {
  [ -f "$1/.ddev/config.baserow.yaml" ] ;
}

# Go to the project a tool was asked about, or say why not.
function baserow_enter_project() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}";
  if [ ! -d "${project_path}" ] ; then
    echo "No project ${PROJECT_NAME} in ${WORKSPACE_ROOT}/${doc_name}." ;
    return 1 ;
  fi
  if ! baserow_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not a Baserow site of this plugin (it has no .ddev/config.baserow.yaml)." ;
    return 1 ;
  fi
  cd "${project_path}" || return 1 ;
}

# Was the site of a project installed with the workspace's first account (built with --install)?
function baserow_is_installed() {
  grep -q '^  - BASEROW_INSTALLED=true$' "${1:-.}/.ddev/config.baserow.yaml" 2>/dev/null ;
}

# What the container tool is told about the site: the official all-in-one image as a service of the project, capped in
# memory, with its files and its database in a volume of the project; the project's web server passes every request on
# to the site, with the upgrade its live connection needs, and answers the container tool's own health check of the web
# container. .ddev/config.baserow.yaml is also the plugin's claim on the project: it tells the web container where the
# site answers and which release it runs.
function baserow_write_ddev_config() {
  local project_path="$1" version="$2" base_url="$3" install="$4" ;
  local secret_key ;
  secret_key="$(head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n')" ;
  mkdir -p "${project_path}/.ddev/nginx_full" || return 1 ;
  cat > "${project_path}/.ddev/config.baserow.yaml" <<YAMLEOF
# Baserow in this project, and the claim of the workspace's Baserow plugin on it. Written by the Baserow builder of the
# workspace; build again rather than editing by hand. The site is the baserow service (.ddev/docker-compose.baserow.yaml);
# the web container passes every request on to it (.ddev/nginx_full/nginx-site.conf) and reads where it answers here.
web_environment:
  - BASEROW_SERVICE=${BASEROW_SERVICE}
  - BASEROW_VERSION=${version}
  - BASEROW_URL=${base_url}
  - BASEROW_INSTALLED=${install}
YAMLEOF
  cat > "${project_path}/.ddev/docker-compose.baserow.yaml" <<YAMLEOF
## The no-code database of this project (its open-source edition, ${version}), all in one container. The project's web
## server passes every request on to it. Its files and its database are in a volume of the project. Written by the
## Baserow builder of the workspace; build again rather than editing by hand.
services:
  baserow:
    container_name: ddev-\${DDEV_SITENAME}-baserow
    image: baserow/baserow:${version}
    restart: "no"
    mem_limit: $(baserow_memory)
    # The image's own health check fails until the first start has set up the database (minutes): the builder waits on
    # the site's API instead, so the container tool does not give up on the project first.
    healthcheck:
      disable: true
    labels:
      com.ddev.site-name: \${DDEV_SITENAME}
      com.ddev.approot: \${DDEV_APPROOT}
    environment:
      - BASEROW_PUBLIC_URL=${base_url}
      - SECRET_KEY=${secret_key}
      - BASEROW_AMOUNT_OF_WORKERS=1
      - BASEROW_AMOUNT_OF_GUNICORN_WORKERS=1
      - BASEROW_RUN_MINIMAL=yes
      # No template import on the first start: it races the set-up of the database and can stop the container.
      - BASEROW_TRIGGER_SYNC_TEMPLATES_AFTER_MIGRATION=false
      - BASEROW_ENABLE_OTEL=false
      - BASEROW_DISABLE_PUBLIC_URL_CHECK=yes
      - BASEROW_EXTRA_ALLOWED_HOSTS=baserow
      - TZ=UTC
    expose:
      - "80"
    volumes:
      - baserow-data:/baserow/data
volumes:
  baserow-data:
    name: ddev-\${DDEV_SITENAME}-baserow-data
YAMLEOF
  cat > "${project_path}/.ddev/nginx_full/nginx-site.conf" <<'NGINXEOF'
# The whole site is the no-code database's container (the baserow service); the web server only passes requests on,
# with the upgrade its live connection (a websocket) needs. Written by the Baserow builder of the workspace.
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
    # The container tool's own health check of the web container asks for its PHP status page: answered here.
    location ~ ^/(phpstatus|ping)$ {
        access_log off;
        fastcgi_pass unix:/run/php-fpm.sock;
        include fastcgi_params;
        fastcgi_param SCRIPT_FILENAME $fastcgi_script_name;
    }
    location / {
        proxy_pass http://baserow:80;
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

# The cap of the site's container: memory in core/config/plugin.baserow.settings.yml (such as 1g, or 1536m), else 2g.
function baserow_memory() {
  local memory="${plugin_baserow_memory:-${BASEROW_DEFAULT_MEMORY}}" ;
  [[ "${memory}" =~ ^[1-9][0-9]*[mg]$ ]] || memory="${BASEROW_DEFAULT_MEMORY}" ;
  echo "${memory}" ;
}

# The site's own address, as the project's claim says it.
function baserow_base_url() {
  sed -n 's/^  - BASEROW_URL=//p' "${1:-.}/.ddev/config.baserow.yaml" ;
}

# Wait until the site's API and its web front end answer, from inside the web container. The first start sets up the
# site's database and takes a few minutes. The site answers only for its own address (any other host is taken for a
# published application of the site; its health check answers 404 to the service's name), so both are asked with it.
# curl asks again every three seconds until they answer, for up to plugin_baserow_wait seconds
# (core/config/plugin.baserow.settings.yml, 900 by default).
function baserow_wait() {
  local limit="${plugin_baserow_wait:-900}" host retry ;
  [[ "${limit}" =~ ^[1-9][0-9]*$ ]] || limit=900 ;
  host="$(baserow_base_url . | sed 's#^https://##')" ;
  retry="--retry ${limit} --retry-delay 3 --retry-all-errors --retry-max-time ${limit} --max-time 20" ;
  if ddev exec "curl -fsS -o /dev/null ${retry} -H 'Host: ${host}' ${BASEROW_SERVICE}/api/_health/ && curl -fsS -o /dev/null ${retry} -H 'Host: ${host}' ${BASEROW_SERVICE}/login" < /dev/null > /dev/null 2>&1 ; then
    return 0 ;
  fi
  echo "The site did not come up within ${limit} s; the end of its log:" ;
  ddev logs -s baserow --tail 60 < /dev/null 2>/dev/null ;
  return 1 ;
}

# The site's own API, by the site script run in the web container through the project's address (the web container
# answers it itself): `accounts`, `cancel`, `counts` or `tidy`. The password goes on standard input, never on a command
# line.
function baserow_site_api() {
  local command="$1" base_url password ;
  base_url="$(baserow_base_url .)" ;
  local plugin="${WORKSPACE_SCRIPTS}/plugins/baserow" ;
  if [ ! -f "${plugin}/baserow-site.py" ] ; then
    echo "baserow-site.py is not in ${plugin}: install the plugin (plugins.sh --install baserow)." ;
    return 1 ;
  fi
  cp "${plugin}/baserow-site.py" .ddev/ || return 1 ;
  set_baserow_users ;
  password="user_administrator_password" ;
  printf '%s\n' "${!password}" | ddev exec "python3 ${BASEROW_ROOT}/.ddev/baserow-site.py ${command} ${base_url}" ;
}

# The release the site runs, as its API says it.
function baserow_versions() {
  local version ;
  version="$(ddev exec "curl -fsS ${BASEROW_SERVICE}/api/settings/" < /dev/null 2>/dev/null | python3 -c 'import json,sys; print(json.load(sys.stdin).get("version",""))' 2>/dev/null)" ;
  echo "Baserow open-source edition ${version:-$(sed -n 's/^  - BASEROW_VERSION=//p' .ddev/config.baserow.yaml)}" ;
}

# Build a Baserow site from nothing: the project, the official images as its services; with --install the first
# account administrator (staff), with --add-users the accounts member and non_member, the workspace Webship and its
# database Webship with the table Orders.
function baserow_build() {
  trim_project_name ;
  local base_url="https://${PROJECT_NAME}.ddev.site" ;
  local version="${BASEROW_VERSION:-${BASEROW_DEFAULT_VERSION}}" ;
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" ;
  local install='false' ;

  if ! [[ "${version}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] ; then
    echo "--baserow-version takes a release tag of the official image such as ${BASEROW_DEFAULT_VERSION} (the default), not ${version}. Nothing was changed." ;
    exit 1 ;
  fi
  if [ "${ADD_USERS}" == 'yes' ] && [ "${INSTALL}" != 'yes' ] ; then
    echo "--add-users needs --install: the default accounts are made by the workspace's first account." ;
    exit 1 ;
  fi
  if [ ${#PROJECT_NAME} -gt 40 ] || ! [[ "${PROJECT_NAME}" =~ ^[a-z0-9][a-z0-9-]*$ ]] ; then
    echo "The project name ${PROJECT_NAME} must be small letters, digits and dashes (its address and its containers take it). Nothing was changed." ;
    exit 1 ;
  fi
  [ "${INSTALL}" == 'yes' ] && install='true' ;

  cd ${WORKSPACE_ROOT}/${doc_name} || exit 1 ;

  # A project of the same name goes first, with its containers and volumes.
  baserow_ddev_locked drop_database ;
  rm -rf "${PROJECT_NAME}" ;
  mkdir -p "${PROJECT_NAME}/public" ;
  cd "${project_path}" || exit 1 ;

  # A generic project whose web server passes every request on to the site's service: no database container of the
  # container tool's own (the site's database is a service of the project), the Node.js of the workspace rule for a
  # test suite run in the web container.
  baserow_ddev_locked ddev config --project-type=generic --webserver-type=nginx-fpm --docroot=public --project-name=${PROJECT_NAME} \
    --omit-containers=db --nodejs-version=$(ddev_nodejs_version) < /dev/null || exit 1 ;
  baserow_write_ddev_config "${project_path}" "${version}" "${base_url}" "${install}" || exit 1 ;

  echo "Starting the project: the official image (baserow/baserow:${version}, about 2 GB on disk) is pulled the first time." ;
  baserow_ddev_locked ddev_up start -y < /dev/null || exit 1 ;
  echo "Waiting for the site: it sets up its database on the first start (a few minutes)." ;
  baserow_wait || exit 1 ;

  if [ "${INSTALL}" == 'yes' ] && [ "${ADD_USERS}" != 'yes' ] ; then
    echo "Making the first account administrator (staff) through the site's API." ;
    baserow_site_api first || { echo "The first account could not be made." ; exit 1 ; } ;
  fi
  if [ "${ADD_USERS}" == 'yes' ] ; then
    echo "Making the default accounts, the workspace Webship and the table Orders through the site's API." ;
    baserow_site_api accounts || { echo "The default accounts could not be made." ; exit 1 ; } ;
  fi

  echo "${doc_name} ${PROJECT_NAME} has been built: $(baserow_versions), at ${base_url}." ;
  if [ "${INSTALL}" == 'yes' ] && [ "${ADD_USERS}" == 'yes' ] ; then
    echo "The default accounts: administrator (staff, Admin of Webship), member (Member of Webship), non_member (no workspace), each @example.com with the workspace's shared password; the test table: Orders of the database Webship." ;
  elif [ "${INSTALL}" == 'yes' ] ; then
    echo "The first account: administrator with the workspace's shared password; add the others with cmd-tools-baserow-cli.sh ${PROJECT_NAME} --add-users." ;
  else
    echo "The site as it comes (built without --install): no account yet; the first one to sign up becomes its staff account." ;
  fi
  users=() ;

  if [ "${LAUNCH}" == 'yes' ] ; then
    ddev launch "${base_url}" ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name};
}

# Make the default accounts through the site's own API (an account that is there already gets its roles and the shared
# password back), with the workspace Webship, its members and the table Orders.
function add_baserow_users() {
  baserow_enter_project || return 1 ;
  if ! baserow_is_installed ; then
    echo "${PROJECT_NAME} has not the workspace's first account (it was built without --install): build it again with --install." ;
    cd ${WORKSPACE_ROOT}/${doc_name}; return 1 ;
  fi
  local user user_name user_mail user_password user_role ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_mail="user_${user}_mail"; user_password="user_${user}_password"; user_role="user_${user}_role";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo "      User mail: ${!user_mail}";
    echo "  User password: the workspace's shared one (set_baserow_users in scripts/functions/fun-baserow.sh)";
    echo "      User role: ${!user_role}";
    echo " ================================================================= ";
  done
  local status=0 ;
  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    baserow_ddev_locked ddev start -y < /dev/null || status=1 ;
  fi
  { baserow_wait > /dev/null && baserow_site_api accounts ; } || status=1 ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${status} ;
}

# Delete the default accounts member and non_member through the site's API; the first account stays.
function cancel_baserow_users() {
  baserow_enter_project || return 1 ;
  if ! baserow_is_installed ; then
    echo "${PROJECT_NAME} has not the workspace's first account (it was built without --install)." ;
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
  baserow_site_api cancel || status=1 ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${status} ;
}

# What cmd-tools-baserow-cli.sh does: the first of --baserow-cli, --restart, --logs, --counts, --tidy, --add-users,
# --cancel-users that was asked for; with none of them, what the site is.
function baserow_cli_tool() {
  trim_project_name ;
  baserow_enter_project || exit 1 ;

  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    baserow_ddev_locked ddev start -y < /dev/null || exit 1 ;
  fi

  if [ ! "${BASEROW_CLI}" == '_none_' ] ; then
    ddev exec -s baserow "./baserow.sh backend-cmd manage ${BASEROW_CLI}" < /dev/null ;
    exit $? ;
  fi

  if [ "${RESTART}" == 'yes' ] ; then
    baserow_ddev_locked ddev restart < /dev/null > /dev/null && baserow_wait || exit 1 ;
    echo "${PROJECT_NAME} is running again: $(baserow_versions)." ;
  elif [ "${LOGS}" == 'yes' ] ; then
    ddev logs -s baserow --tail 200 < /dev/null ;
  elif [ "${COUNTS}" == 'yes' ] ; then
    baserow_site_api counts ;
  elif [ "${TIDY}" == 'yes' ] ; then
    baserow_site_api tidy ;
  elif [ "${ADD_USERS}" == 'yes' ] ; then
    set_baserow_users ;
    add_baserow_users ;
  elif [ "${CANCEL_USERS}" == 'yes' ] ; then
    set_baserow_users ;
    cancel_baserow_users ;
  else
    echo "${doc_name}/${PROJECT_NAME}: $(baserow_versions)" ;
    echo "  the site:  $(baserow_base_url .)" ;
    if baserow_is_installed ; then
      echo "Accounts (each @example.com, the workspace's shared password):" ;
      echo "  administrator (staff, Admin of Webship), member (Member of Webship), non_member (no workspace)" ;
      echo "  (cmd-tools-baserow-cli.sh ${PROJECT_NAME} --counts says what the site holds)" ;
    else
      echo "  the site as it comes (built without --install): no account yet, no default accounts" ;
    fi
  fi
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The step pack in the testing stack of a Baserow site. The core's testing_configure calls this in the project folder
# once webship-js is scaffolded and before the dependencies are installed; for a project that is not one of this
# plugin's it changes nothing.
#
# It adds the pack to package.json, lists its step definitions in cucumber.js after webship-js's own, gives cucumber.js
# the tags that keep the pack's assertions that must fail out of a normal run, the manager account of the clean-up, the
# browser messages that are not the app's fault, and the users registry of the default accounts (a handle a scenario
# reads, mapped to an account), and writes a first feature when the project has none of its own. Every part is skipped when it is
# already there, so a second run adds what the first missed and never resets a suite.
function testing_configure_baserow() {
  local project_path="$1";
  baserow_is_project "${project_path}" || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  Baserow: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi

  echo "Adding the Baserow step pack (${BASEROW_STEPS_PACKAGE} ${BASEROW_STEPS_VERSION}).";
  set_baserow_users ;
  local registry="" user user_mail user_password ;
  for user in "${users[@]}" ; do
    user_mail="user_${user}_mail"; user_password="user_${user}_password";
    registry="${registry}${user}|${!user_mail}|${!user_password}"$'\n' ;
  done

  local site_name ;
  site_name="$(sed -n 's/^name:[[:space:]]*"\{0,1\}\([A-Za-z0-9._-]*\)"\{0,1\}[[:space:]]*$/\1/p' "${project_path}/.ddev/config.yaml" | head -n 1)" ;

  python3 - "${project_path}" "${BASEROW_STEPS_PACKAGE}" "${BASEROW_STEPS_VERSION}" 'CMS' "${registry}" "https://${site_name:-${PROJECT_NAME}}.ddev.site" <<'PYEOF' || return 1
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
        pad + "// The account that removes what a scenario made (rows, fields and views named \"Webship test ...\", the filters, sorts and hidden fields of the views), through the site's API: an admin of the workspace.",
        pad + "manager: process.env.MANAGER || 'administrator',",
    ]
    print('  cucumber.js: the manager account of the clean-up')
if not re.search(r"^[ \t]*javascript:", src, re.M):
    additions += [
        pad + "// Not the app's fault, so left out: a refused sign-in or sign-up answers 401 or 400 (logged as a failed resource).",
        pad + "javascript: { mode: process.env.WEBSHIP_JS_ERROR_MODE || 'warn', levels: ['error'], ignore: 'status of 40[01]', beforeScenario: false, afterScenario: true },",
    ]
if not re.search(r"^[ \t]*users:[ \t]*\{", src, re.M):
    rows = [r.split('|') for r in registry.splitlines() if r.strip()]
    additions += [
        pad + "// The users registry: a handle a scenario reads, mapped to an account of the site (the default accounts:",
        pad + "// cmd-tools-baserow-cli.sh --add-users). Override one with %s_<HANDLE>_USERNAME, _EMAIL and _PASSWORD." % prefix,
        pad + "users: {",
    ]
    for handle, mail, password in rows:
        env = '%s_%s' % (prefix, handle.upper())
        additions.append(pad + "  %s: { username: process.env.%s_USERNAME || '%s', email: process.env.%s_EMAIL || '%s', password: process.env.%s_PASSWORD || '%s' }," % (handle, env, handle, env, mail, env, password))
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
  local feature="${WORKSPACE_SCRIPTS}/plugins/baserow/site.feature" ;
  if [ -f "${feature}" ] && [ ! -f "${project_path}/tests/features/site.feature" ] ; then
    mkdir -p "${project_path}/tests/features" && cp "${feature}" "${project_path}/tests/features/site.feature" \
      && echo "  tests/features/site.feature: a first feature for the sign-in, the accounts and the test page" ;
  fi

  # The scenarios log in as the default accounts and use the test page: make sure a site with its first account has
  # them, once it answers again (installing the webship-js add-on restarts the project, and the site with it).
  if baserow_is_installed "${project_path}" ; then
    if ( cd "${project_path}" && baserow_wait > /dev/null 2>&1 && baserow_site_api accounts > /dev/null 2>&1 ) ; then
      echo "  the default accounts are in the site (${users[*]}), with the workspace Webship and the table Orders" ;
    else
      echo "  The default accounts could not be made: is the site running (ddev start in ${project_path})?" ;
    fi
  else
    echo "  ${PROJECT_NAME:-the site} has no first account (built without --install): the scenarios of tests/features/site.feature do not apply." ;
  fi
}

# One ddev config, start, restart or delete at a time on this machine: each one can recreate DDEV's shared router,
# and two at once can leave it removed, taking every *.ddev.site address down. The lock is the one the dashboard and
# the core's ddev wrapper hold (WORKSPACE_DDEV_LOCK names another file); a caller that holds it already says so with
# DDEV_ROUTER_LOCK_HELD, and then it is not taken again. The wait for it is plugin_baserow_lock_wait seconds
# (core/config/plugin.baserow.settings.yml, 1800 by default). With no flock on the machine the command runs as before.
function baserow_ddev_locked() {
  local lock="${WORKSPACE_DDEV_LOCK:-${WORKSPACE_ROOT}/.ddev-router.lock}" wait="${plugin_baserow_lock_wait:-1800}" fd rc ;
  [[ "${wait}" =~ ^[0-9]+$ ]] || wait=1800 ;
  if [ -n "${DDEV_ROUTER_LOCK_HELD:-}" ] || ! command -v flock > /dev/null 2>&1 || ! { exec {fd}>> "${lock}" ; } 2> /dev/null ; then
    "$@" ;
    return $? ;
  fi
  if ! flock -x -n "${fd}" ; then
    echo "Waiting for another ddev config or start on this machine to finish (${lock})." ;
    if ! flock -x -w "${wait}" "${fd}" ; then
      exec {fd}>&- ;
      echo "The ddev lock ${lock} was not free after ${wait} s." ;
      return 1 ;
    fi
  fi
  ( exec {fd}>&- ; export DDEV_ROUTER_LOCK_HELD=1 ; "$@" ) ;
  rc=$? ;
  exec {fd}>&- ;
  return ${rc} ;
}
