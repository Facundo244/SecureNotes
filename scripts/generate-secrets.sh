
#!/usr/bin/env bash

set -euo pipefail

cd "$(dirname "$0")/.."

umask 077

mkdir -p secrets
chmod 700 secrets

# Generar random pass si   una no eciste
if [ ! -f secrets/redis_password ]; then
    openssl rand -hex 32 > secrets/redis_password
fi

# Generar SHA-256 password hash
PASSWORD_HASH=$(tr -d '\r\n' < secrets/redis_password \
    | sha256sum | cut -d ' ' -f1)

# Crear restricted Redis ACL
ACL_TEMP=$(mktemp secrets/redis_acl.XXXXXX)

printf 'user default reset on #%s ~securenotes:notes -@all +ping +hello +auth +select +client|setinfo +client|setname +lrange +lpush +ltrim +multi +exec +discard\n' \
    "$PASSWORD_HASH" > "$ACL_TEMP"

mv "$ACL_TEMP" secrets/redis_acl

# Permitis Non-root containers para leer los archivos montados
# El directorio host queda restricted porque es owner
chmod 444 secrets/redis_password
chmod 444 secrets/redis_acl

unset PASSWORD_HASH

echo "Redis secrets generated successfully."
