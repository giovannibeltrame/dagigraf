<?php
/**
 * Receives the "Fale conosco" form and emails it to Dagigraf through the host's mail().
 *
 * Redirects (303) to /fale-conosco/#enviado on success, #invalido when a field fails
 * validation and #erro when mail() fails; the page shows the matching message with CSS
 * :target, so it works without JavaScript. A filled honeypot field ("armadilha") is
 * treated as success without sending, and so is a "tempo" (milliseconds the page was open,
 * set by the page's script) under MINIMO_MS. Without JavaScript "tempo" is empty and the
 * time check is skipped.
 */

declare(strict_types=1);

const DESTINO = 'ismael@dagigraf.com.br';
const REMETENTE = 'ismael@dagigraf.com.br';
const PAGINA = '/fale-conosco/';
const MINIMO_MS = 3000;
const TIPOS = ['Impressão', 'Materiais gráficos', 'Papelaria', 'Outro'];
const TELEFONE = '/^[\s()+.\-]*(?:\d[\s()+.\-]*){10,13}$/';

/**
 * Sends the 303 redirect back to the contact page's status message and stops.
 */
function voltar(string $status): never
{
    header('Location: ' . PAGINA . '#' . $status, true, 303);
    exit;
}

/**
 * Returns a trimmed single-line value from POST, or '' when absent.
 */
function campo(string $nome, int $max): string
{
    $valor = $_POST[$nome] ?? '';
    if (!is_string($valor)) {
        return '';
    }
    $valor = trim(preg_replace('/[\r\n\t]+/', ' ', $valor) ?? '');
    return mb_substr($valor, 0, $max);
}

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    header('Allow: POST', true, 405);
    exit;
}

if (campo('armadilha', 200) !== '') {
    voltar('enviado');
}

$tempo = campo('tempo', 20);
if ($tempo !== '' && (!ctype_digit($tempo) || (int) $tempo < MINIMO_MS)) {
    voltar('enviado');
}

$nome = campo('nome', 80);
$telefone = campo('telefone', 20);
$email = campo('email', 120);
$tipo = campo('tipo', 40);
$mensagem = $_POST['mensagem'] ?? '';
$mensagem = is_string($mensagem) ? trim(mb_substr(str_replace(["\r\n", "\r"], "\n", $mensagem), 0, 2000)) : '';

if (
    $nome === ''
    || $mensagem === ''
    || preg_match(TELEFONE, $telefone) !== 1
    || filter_var($email, FILTER_VALIDATE_EMAIL) === false
    || ($tipo !== '' && !in_array($tipo, TIPOS, true))
) {
    voltar('invalido');
}

$assunto = 'Contato pelo site: ' . $nome;
$corpo = "Nome: {$nome}\n"
    . "Telefone: {$telefone}\n"
    . "E-mail: {$email}\n"
    . 'O que precisa: ' . ($tipo !== '' ? $tipo : '-') . "\n\n"
    . $mensagem . "\n";

$cabecalhos = [
    'From' => 'Site Dagigraf <' . REMETENTE . '>',
    'Reply-To' => $email,
    'Content-Type' => 'text/plain; charset=UTF-8',
    'Content-Transfer-Encoding' => 'quoted-printable',
    'MIME-Version' => '1.0',
];

$enviado = mail(
    DESTINO,
    mb_encode_mimeheader($assunto, 'UTF-8', 'B', "\r\n", strlen('Subject: ')),
    quoted_printable_encode(str_replace("\n", "\r\n", $corpo)),
    $cabecalhos,
    '-f' . REMETENTE
);

voltar($enviado ? 'enviado' : 'erro');
