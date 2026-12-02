#!/bin/sh
set -eu

raiz=$(cd "$(dirname "$0")/.." && pwd)
imagem=${PHP_IMAGE:-php:8.3-cli}
nome=dagigraf-php-test-$$
porta=${PHP_TEST_PORT:-18080}

temp=$(mktemp -d)
printf '#!/bin/sh\ncat >> /tmp/mail.txt\n' > "$temp/sendmail"
chmod 755 "$temp/sendmail"

docker run -d --rm --name "$nome" -p "127.0.0.1:$porta:8000" \
  -v "$raiz/public:/srv:ro" -v "$temp:/fake:ro" -w /srv "$imagem" \
  php -d sendmail_path=/fake/sendmail -S 0.0.0.0:8000 >/dev/null
trap 'docker rm -f "$nome" >/dev/null 2>&1 || true; rm -rf "$temp"' EXIT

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

verifica "GET is rejected" "405 " "$(curl -s -o /dev/null -w '%{http_code} %{redirect_url}' "http://127.0.0.1:$porta/contato.php")"

verifica "valid message is sent" \
  "303 http://127.0.0.1:$porta/fale-conosco/?status=enviado#formulario" \
  "$(posta --data-urlencode 'nome=Maria Teste' --data-urlencode 'telefone=(41) 90000-0000' \
    --data-urlencode 'email=maria@example.com' --data-urlencode 'tipo=Papelaria' \
    --data-urlencode 'mensagem=Quero 500 blocos.')"

correio=$(docker exec "$nome" cat /tmp/mail.txt 2>/dev/null || true)
verifica "mail goes to ismael@" "1" "$(printf '%s' "$correio" | grep -c '^To: ismael@dagigraf.com.br' || true)"
verifica "reply-to is the visitor" "1" "$(printf '%s' "$correio" | grep -c '^Reply-To: maria@example.com' || true)"
verifica "body carries the message" "1" "$(printf '%s' "$correio" | grep -c '^Quero 500 blocos.' || true)"

verifica "invalid e-mail is refused" \
  "303 http://127.0.0.1:$porta/fale-conosco/?status=erro#formulario" \
  "$(posta --data-urlencode 'nome=Maria' --data-urlencode 'telefone=1' \
    --data-urlencode 'email=nao-e-email' --data-urlencode 'mensagem=Oi')"

verifica "missing message is refused" \
  "303 http://127.0.0.1:$porta/fale-conosco/?status=erro#formulario" \
  "$(posta --data-urlencode 'nome=Maria' --data-urlencode 'telefone=1' \
    --data-urlencode 'email=maria@example.com')"

verifica "header injection in e-mail is refused" \
  "303 http://127.0.0.1:$porta/fale-conosco/?status=erro#formulario" \
  "$(posta --data-urlencode 'nome=Maria' --data-urlencode 'telefone=1' \
    --data-urlencode "$(printf 'email=a@example.com\nBcc: x@example.com')" --data-urlencode 'mensagem=Oi')"

antes=$(docker exec "$nome" sh -c 'grep -c "^To:" /tmp/mail.txt')
verifica "honeypot pretends success" \
  "303 http://127.0.0.1:$porta/fale-conosco/?status=enviado#formulario" \
  "$(posta --data-urlencode 'nome=Bot' --data-urlencode 'telefone=1' \
    --data-urlencode 'email=bot@example.com' --data-urlencode 'mensagem=spam' --data-urlencode 'site=http://spam')"
verifica "honeypot sends nothing" "$antes" "$(docker exec "$nome" sh -c 'grep -c "^To:" /tmp/mail.txt')"

verifica "no Bcc header ever reached mail()" "0" "$(docker exec "$nome" sh -c 'grep -ci "^Bcc:" /tmp/mail.txt' || true)"

[ "$falhas" -eq 0 ] || { echo "$falhas failure(s)"; exit 1; }
echo "all PHP checks passed"
