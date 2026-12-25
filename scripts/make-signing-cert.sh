#!/bin/bash
# 이 맥에서만 쓰는 개발용 서명 인증서를 로그인 키체인에 만든다 (한 번만 실행)
# 서명이 같으면 다시 빌드해도 macOS가 같은 앱으로 보고 손쉬운 사용 권한을 유지한다
set -euo pipefail
NAME="Trackpad Control Dev"
KEYCHAIN="$(security login-keychain | sed 's/^ *"//; s/"$//')"

if security find-identity -p codesigning "$KEYCHAIN" | grep -qF "\"$NAME\""; then
    echo "이미 있음: $NAME"
    exit 0
fi

umask 077
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
cat > "$TMP/cert.conf" <<CONF
[req]
distinguished_name = dn
x509_extensions = ext
prompt = no
[dn]
CN = $NAME
[ext]
basicConstraints = critical,CA:false
keyUsage = critical,digitalSignature
extendedKeyUsage = critical,codeSigning
CONF
PASS="$(/usr/bin/openssl rand -hex 16)"
/usr/bin/openssl req -x509 -newkey rsa:2048 -nodes -days 3650 -config "$TMP/cert.conf" \
    -keyout "$TMP/key.pem" -out "$TMP/cert.pem" 2>/dev/null
/usr/bin/openssl pkcs12 -export -name "$NAME" -inkey "$TMP/key.pem" -in "$TMP/cert.pem" \
    -out "$TMP/cert.p12" -passout "pass:$PASS"
# 이 열쇠는 codesign만 쓸 수 있게 한다
security import "$TMP/cert.p12" -k "$KEYCHAIN" -P "$PASS" -T /usr/bin/codesign
echo "만듦: $NAME"
