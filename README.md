# Mills Web

Pacote `mills.web`. Roteamento em memória por método e caminho exato, com Request e Response. Registre os handlers antes do primeiro dispatch. A tabela de rotas fica congelada no primeiro uso. Uma segunda tabela mantém a lista de métodos para respostas 405.

```moi
let router = Router()
router.on("GET","/health",(req: Request) -> Response.text(200,"ok"))
let reply = router.dispatch(Request("GET","/health","",HttpHeaders(),""))
```

O adaptador de transporte fornece caminho normalizado, query separada, HttpHeaders e corpo textual. Ele cuida de sockets, TLS, limites, enquadramento, validação do tráfego e serialização. O pacote não inicia um servidor. Os métodos aceitos usam letras maiúsculas. Registre HEAD explicitamente. O roteador evita corpo para HEAD e Response suprime o conteúdo de 204, 205 e 304. Response.json recebe JSON previamente codificado. Use uma instância por executor.

O exemplo opcional [Session.moi](example/Session.moi) combina cookies, JWT e falhas tipadas. Com mills-security-web ao lado deste repositório, execute `(cd example && moil run Session.moi)`. Os testes e o pacote principal dependem apenas da biblioteca padrão.

## Headers

Pacote `mills.web`. O índice por nome ASCII normalizado aponta para a primeira ocorrência. Uma cadeia por campo preserva a ordem das repetições sem concatenar Set-Cookie.

```moi
let fields = Headers()
fields.add("X-Request-ID","abc")
let id = fields.single("x-request-id","")
let ordered = fields.snapshot()
```

single devolve o fallback quando o campo está ausente ou é ambíguo. values percorre apenas as ocorrências desejadas. snapshot copia para HttpHeaders da biblioteca padrão. A validação de nomes e valores usa HttpHeaders.add. Limites por instância de 128 campos e 32 KiB, contando os separadores. A política de campos HTTP específicos e a validação do enquadramento pertencem ao transporte.

## Cookies

Pacote `mills.web`. Integração com HttpHeaders da biblioteca padrão.

```moi
let id = Cookies.read(requestHeaders,"__Host-session")
let sent = Cookies.set(responseHeaders,"__Host-session",token,"Strict")
let cleared = Cookies.clear(responseHeaders,"legacy")
```

A leitura diferencia maiúsculas, ausência e valor vazio. Percorre os campos Cookie e rejeita nomes repetidos para a chave pedida. O limite de leitura é 8 KiB. A escrita aceita valores ASCII sem aspas e gera um Set-Cookie separado de até 4 KiB. A política fixa inclui Secure, HttpOnly, Path=/ e ausência de Domain. Escolha Strict, Lax ou None em SameSite. A expiração usa Max-Age=0. O pacote não armazena sessões nem implementa um navegador.

[Referência de Set-Cookie](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Set-Cookie)

## HTTP Errors

Pacote `mills.web`. Em Moi, propague a falha com Result e trate-a uma vez na borda HTTP.

```moi
func requireUser(found: bool): Result<void,HttpError> {
    if !found { return Failure<HttpError>(HttpError(404,"user lookup failed")) }
    return Success<void>()
}
```

code aceita 400 a 599 e converte valores inválidos em 500. message contém o diagnóstico interno. problem emite JSON com status e título públicos fixos. headers retorna Content-Type application/problem+json, Cache-Control no-store e desafio Bearer para 401. O adaptador pode acrescentar outros campos específicos, como Allow em uma resposta 405. Nunca exponha message ao cliente.

Use Router.handle para converter uma falha tipada em resposta HTTP. Use Router.on quando o handler já devolve Response.

```moi
func reject(req: Request): Result<Response,HttpError> {
    return Failure<HttpError>(HttpError(403,"private diagnostic"))
}
```

Registre com `router.handle("GET","/private",reject)`. O corpo devolvido contém apenas o status e o título. Os tipos Request, Response, Router, HttpError, Cookies e Headers ficam no mesmo pacote `mills.web`.

## Logs

Configure `Router().withLogger(logger)` antes do primeiro dispatch. O Logger da biblioteca padrão recebe um evento `mills.web.response status=403` por resposta. O nível é INFO para sucesso e redirecionamento, WARN para 4xx e ERROR para 5xx. O evento não contém URI, query, cabeçalhos, corpo nem mensagem privada. [Teste de filtragem](tests/Logging.moi).

## Compilar e testar

```sh
set -e
mkdir -p build
(cd tests && for test in *.moi; do case "$test" in *Benchmark*) continue ;; esac; moil run "$test"; done)
(cd compile && moil build Exports.moi --opt speed --emit-mon mills.web -o ../build/mills.web.mlbc)
```

[Licença Apache 2.0](LICENSE)

## Custo do despacho

O registro valida os métodos e caminhos antes de indexá-los. Uma chave existente já tem formato válido. Quando não há correspondência, o roteador valida a entrada para distinguir 400 de 404 e 405.

Em três execuções alternadas após aquecimento, [Benchmark.moi](tests/Benchmark.moi) realizou 100 mil despachos POST em memória. A mediana de tempo real caiu de 2,82 s para 2,04 s no macOS ARM64 com Moil 0.0.0-dev e otimização speed. O teste reutiliza o pedido e cria uma resposta a cada chamada. Não inclui parsing de rede, TLS ou sockets.
