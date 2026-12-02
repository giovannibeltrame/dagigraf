#!/bin/sh
set -eu

raiz=$(cd "$(dirname "$0")/.." && pwd)
imagem=${PHP_IMAGE:-php:8.3-cli}
nome=dagigraf-php-test-$$
porta=${PHP_TEST_PORT:-18080}

temp=$(mktemp -d)
trap 'docker rm -f "$nome" >/dev/null 2>&1 || true; rm -rf "$temp"' EXIT
printf '#!/bin/sh\ncat >> /tmp/mail.txt\n' > "$temp/sendmail"
chmod 755 "$temp/sendmail"

docker run -d --rm --name "$nome" -p "127.0.0.1:$porta:8000" \
  -v "$raiz/public:/srv:ro" -v "$temp:/fake:ro" -w /srv "$imagem" \
  php -d sendmail_path=/fake/sendmail -S 0.0.0.0:8000 >/dev/null

for _ in $(seq 1 30); do
  curl -s -o /dev/null "http://127.0.0.1:$porta/robots.txt" && break
  sleep 0.5
done

falhas=0

verifica() {
  descricao=$1
  esperado=$2
  obtido=$3
  if [ "$obtido" = "$esperado" ]; then
    echo "ok - $descricao"
  else
    echo "not ok - $descricao: expected '$esperado', got '$obtido'"
    falhas=$((falhas + 1))
  fi
}

posta() {
  curl -s -o /dev/null -w '%{http_code} %{redirect_url}' "$@" "http://127.0.0.1:$porta/contato.php"
}

enviado="303 http://127.0.0.1:$porta/fale-conosco/#enviado"
invalido="303 http://127.0.0.1:$porta/fale-conosco/#invalido"

envios() {
  docker exec "$nome" sh -c 'grep -c "^To:" /tmp/mail.txt'
}

verifica "GET is rejected" "405 " "$(posta)"

verifica "valid message is sent" \
  "$enviado" \
  "$(posta --data-urlencode 'nome=Maria Teste' --data-urlencode 'telefone=(41) 90000-0000' \
    --data-urlencode 'email=maria@example.com' --data-urlencode 'tipo=Papelaria' \
    --data-urlencode 'mensagem=Quero 500 blocos.')"

correio=$(docker exec "$nome" cat /tmp/mail.txt 2>/dev/null || true)
verifica "mail goes to ismael@" "1" "$(printf '%s' "$correio" | grep -c '^To: ismael@dagigraf.com.br' || true)"
verifica "reply-to is the visitor" "1" "$(printf '%s' "$correio" | grep -c '^Reply-To: maria@example.com' || true)"
verifica "body carries the message" "1" "$(printf '%s' "$correio" | grep -c '^Quero 500 blocos.' || true)"

longo=$(printf 'ação %.0s' $(seq 1 400))
verifica "long accented message is sent" \
  "$enviado" \
  "$(posta --data-urlencode "nome=$(printf 'João Ação %.0s' $(seq 1 12))" --data-urlencode 'telefone=(41) 90000-0000' \
    --data-urlencode 'email=maria@example.com' --data-urlencode "$(printf 'mensagem=%s\r\nlinha 2' "$longo")")"

correio=$(docker exec "$nome" cat /tmp/mail.txt 2>/dev/null || true)
verifica "no mail line exceeds 998 octets" "0" "$(printf '%s\n' "$correio" | awk 'length > 998' | wc -l | tr -d ' ')"
verifica "encoded subject words stay within 75 chars" "0" \
  "$(printf '%s' "$correio" | grep -o '=?UTF-8?B?[^?]*?=' | awk 'length > 75' | wc -l | tr -d ' ')"
verifica "every mail line ends in CRLF" "0" "$(docker exec "$nome" sh -c 'grep -cv "$(printf "\r")\$" /tmp/mail.txt' || true)"
verifica "accented message survives encoding" "1" \
  "$(docker exec "$nome" php -r 'echo quoted_printable_decode(file_get_contents("/tmp/mail.txt"));' | grep -c '^ação ação' || true)"

verifica "invalid e-mail is refused" \
  "$invalido" \
  "$(posta --data-urlencode 'nome=Maria' --data-urlencode 'telefone=(41) 90000-0000' \
    --data-urlencode 'email=nao-e-email' --data-urlencode 'mensagem=Oi')"

verifica "missing message is refused" \
  "$invalido" \
  "$(posta --data-urlencode 'nome=Maria' --data-urlencode 'telefone=(41) 90000-0000' \
    --data-urlencode 'email=maria@example.com')"

verifica "whitespace-only message is refused" \
  "$invalido" \
  "$(posta --data-urlencode 'nome=Maria' --data-urlencode 'telefone=(41) 90000-0000' \
    --data-urlencode 'email=maria@example.com' --data-urlencode 'mensagem=   ')"

verifica "letters in the phone are refused" \
  "$invalido" \
  "$(posta --data-urlencode 'nome=Maria' --data-urlencode 'telefone=quarenta e um' \
    --data-urlencode 'email=maria@example.com' --data-urlencode 'mensagem=Oi')"

verifica "a phone without DDD is refused" \
  "$invalido" \
  "$(posta --data-urlencode 'nome=Maria' --data-urlencode 'telefone=99634-2644' \
    --data-urlencode 'email=maria@example.com' --data-urlencode 'mensagem=Oi')"

verifica "an unknown tipo is refused" \
  "$invalido" \
  "$(posta --data-urlencode 'nome=Maria' --data-urlencode 'telefone=(41) 90000-0000' \
    --data-urlencode 'email=maria@example.com' --data-urlencode 'tipo=<b>x</b>' --data-urlencode 'mensagem=Oi')"

verifica "header injection in e-mail is refused" \
  "$invalido" \
  "$(posta --data-urlencode 'nome=Maria' --data-urlencode 'telefone=(41) 90000-0000' \
    --data-urlencode "$(printf 'email=a@example.com\nBcc: x@example.com')" --data-urlencode 'mensagem=Oi')"

antes=$(envios)
verifica "honeypot pretends success" \
  "$enviado" \
  "$(posta --data-urlencode 'nome=Bot' --data-urlencode 'telefone=(41) 90000-0000' \
    --data-urlencode 'email=bot@example.com' --data-urlencode 'mensagem=spam' --data-urlencode 'armadilha=http://spam')"
verifica "honeypot sends nothing" "$antes" "$(envios)"

antes=$(envios)
verifica "a submit faster than 3 s pretends success" \
  "$enviado" \
  "$(posta --data-urlencode 'nome=Bot' --data-urlencode 'telefone=(41) 90000-0000' \
    --data-urlencode 'email=bot@example.com' --data-urlencode 'mensagem=spam' --data-urlencode 'tempo=800')"
verifica "a fast submit sends nothing" "$antes" "$(envios)"

verifica "a submit after 3 s is sent" \
  "$enviado" \
  "$(posta --data-urlencode 'nome=Maria' --data-urlencode 'telefone=(41) 90000-0000' \
    --data-urlencode 'email=maria@example.com' --data-urlencode 'mensagem=Oi' --data-urlencode 'tempo=45000')"
verifica "the slow submit reached mail()" "$((antes + 1))" "$(envios)"

verifica "no Bcc header ever reached mail()" "0" "$(docker exec "$nome" sh -c 'grep -ci "^Bcc:" /tmp/mail.txt' || true)"

[ "$falhas" -eq 0 ] || { echo "$falhas failure(s)"; exit 1; }
echo "all PHP checks passed"
