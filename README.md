# Mills Web
## Recursos e injeção por construtor

O gerador em `mills.web.codegen` lê um arquivo de entrada Moi com as declarações da aplicação. [Users.moi.in](sample/Users.moi.in) contém o exemplo executável. [Sql.moi.in](sample/Sql.moi.in) liga a rota ao banco e verifica a leitura e a atualização com um driver de teste.

```moi
@Resource("/users")
class Users {
    private var service: UserService
    public constructor(service: UserService) { this.service = service }

    @GetMapping("/:id")
    public method find(id: string): HttpResponse {
        return HttpResponse.Ok(this.service.lookup(id))
    }
}
```

Use o Moil com suporte a `@CompilationTime`, `ParameterPack` e `moilang.properties`. A variável `MOIL` seleciona o executável e `MOIL_LIBRARY_ROOT` seleciona a biblioteca correspondente. Os exemplos usam os repositórios irmãos mills-core, mills-di e mills-persistence-database indicados nos arquivos de projeto.

```sh
./sample/check.sh
./mills-generate sample/Users.moi.in > sample/Main.moi
(cd sample && "${MOIL:-moil}" run Main.moi)
```

O gerador resolve `@Service`, `@Repository` e `@Resource` por tipo concreto, ordena os construtores e rejeita ciclos, dependências ausentes e tipos duplicados. Declare um construtor com parâmetros nomeados e tipos simples ou deixe a classe sem dependências. O compilador especializa as fábricas de `mills.di.Injector` e os callbacks de `mills.web.Mapping` via `@CompilationTime`. Cada chamada a `WebApplication.install(router)` cria uma instância por classe e registra um lote. Confira o retorno booleano. Com um parâmetro de construtor `Database`, passe a conexão em `WebApplication.install(router, db)`. O chamador continua responsável por ela.

Há macros GetMapping, PostMapping, PutMapping, PatchMapping, DeleteMapping, HeadMapping e OptionsMapping. O sufixo `"/"` usa a raiz do recurso. Os parâmetros seguem os nomes e a ordem do caminho. `/:id` exige string, `/:id:int32` exige int32. Um último parâmetro HttpRequest é opcional. Veja os demais tipos em Variáveis de caminho. A validação dos valores da rede continua no Router.

A geração é uma etapa explícita de build. Mantenha os modelos, recursos e serviços anotados na mesma entrada. O gerador não percorre imports nem interpreta expressões em argumentos das macros. No arquivo gerado, o Moil valida as macros e as chamadas. As APIs de registro direto continuam disponíveis.

## Registro direto


O pacote `mills.web` registra uma ou mais rotas em uma chamada a `Router.on(batch: HttpRoute...): bool`. Cada rota reúne método, caminho e um handler que recebe `HttpRequest` e devolve o enum `HttpResponse`.

```moi
let router = Router()
let value = "orders"
let registered = router.on(
    HttpRoute.POST("/${value}", (request: HttpRequest) -> {
        if request.body == "" { return HttpResponse.BadRequest("Pedido vazio") }
        return HttpResponse.SeeOther("/orders/7")
    }),
    HttpRoute.GET("/orders/7", (request: HttpRequest) -> HttpResponse.Ok("Pedido 7")),
    HttpRoute.GET("/orders/8", (request: HttpRequest) -> HttpResponse.NotFound("Pedido ausente"))
)
```

O caminho `"/${value}"` é interpolado no registro. O roteador procura primeiro a combinação exata de método e caminho. Há construtores para GET, POST, PUT, PATCH, DELETE, HEAD e OPTIONS. Use `router.on(routes...)` para expandir um array de rotas. Veja o [teste executável](tests/Typed.moi).

Confira o retorno antes de iniciar a aplicação. Um lote vazio, um caminho inválido ou uma combinação de método e caminho repetida no lote ou na tabela faz a chamada devolver `false` sem registrar nenhuma das novas rotas. O primeiro `dispatch` congela a tabela e os registros seguintes devolvem `false`. A validação do lote ocorre apenas no registro. Rotas literais usam um índice direto. O roteador só divide o caminho em segmentos se a busca exata falhar e houver rotas com variáveis. Os padrões são analisados no registro e agrupados pelo primeiro segmento literal ou por raiz variável.

`dispatch` devolve uma `Response` com status, cabeçalhos e corpo. `SeeOther` exige um destino não vazio e produz 303 com Location. Um destino vazio ou rejeitado por HttpHeaders gera um erro 500. Use `HttpResponse.Custom(reply)` para preservar uma resposta com cabeçalhos próprios e `HttpResponse.Problem(error)` para um HttpError.

Ao migrar, troque `Request` por `HttpRequest`. A assinatura anterior `router.on(verb,path,callback)` passou para `router.register(verb,path,callback)` e continua aceitando handlers que devolvem `Response`.

## Variáveis de caminho

Declare as rotas uma vez em [plan/Generate.moi](plan/Generate.moi). O segmento `/:pathVar` é uma string. Use `/:pathVar:int8` para selecionar valores de −128 a 127.

```moi
let routes = RouteSource()
if !routes.add("ById","POST","/:pathVar:int8") { return 1 }
if !routes.add("ByName","POST","/:pathVar") { return 2 }
Console.print(routes.emit("typed"))
```

Na aplicação, importe `typed.Routes`. Cada método gerado cria um `HttpRoute.POST` com o caminho declarado. O compilador infere o tipo de `request` a partir do método. Os campos ficam em `request.pathVariables` e o pedido original em `request.raw`.

```moi
let registered = router.on(
    Routes.ById((request) -> {
        let id: int8 = request.pathVariables.pathVar
        if id == 7 { return HttpResponse.Ok(request.raw.body) }
        return HttpResponse.NotFound("unknown")
    }),
    Routes.ByName((request) -> {
        let name: string = request.pathVariables.pathVar
        return HttpResponse.Ok(name)
    })
)
```

Execute a geração antes de compilar, inclusive em CI. O exemplo completo em [typed/Check.moi](typed/Check.moi) também combina duas variáveis em `/teams/:team/:id:int8`.

```sh
set -e
mkdir -p build
(cd plan && moil run Generate.moi > ../build/Routes.moi)
mv build/Routes.moi typed/Routes.moi
(cd typed && moil build Check.moi --opt speed -o ../build/check.mlbc && moil run Check.moi)
```

O Moil verifica os campos e tipos do código gerado. No exemplo, `request.pathVariables.missing` falha na compilação, assim como atribuir o campo de ByName a um `int8`. O valor recebido pela rede é verificado durante o despacho. Em rotas registradas diretamente com `HttpRoute.POST("/:pathVar", ...)`, o tipo comum `HttpRequest` oferece `pathString("pathVar")` e `pathInt8("pathVar")`, que devolvem Option. A geração é necessária para acessar os campos por ponto.

Para o mesmo método, o primeiro segmento diferente decide a prioridade. A ordem é literal, `tsid`, `ulid`, `uuid`, `bool`, `int8`, `int32`, `float64` e `string`, independentemente da ordem de registro. O segmento inteiro deve corresponder. `int8` aceita dígitos ASCII com sinal negativo opcional. `string` aceita qualquer segmento não vazio. Assim, `/127` seleciona ById, enquanto `/128` e `/ana` selecionam ByName.

Cada variável ocupa um segmento completo e usa um identificador Moi único no caminho. Tipos desconhecidos e rotas equivalentes que só mudam o nome da variável invalidam o lote. Veja [Variables.moi](tests/Variables.moi) e [Generation.moi](tests/Generation.moi).

### Conversões de segmentos

O gerador e o roteador usam o mesmo padrão. Em `/data/:key:uuid/:price:float/:active:bool/:count:int32`, o campo `request.pathVariables.key` tem tipo `mills.web.Uuid`, e `request.pathVariables.price` tem tipo `moilang.library.math.Float64`.

| Sufixo | Tipo gerado | Leitura direta | Valores |
| --- | --- | --- | --- |
| `:ulid` | Ulid | pathUlid | 26 caracteres Base32 de Crockford |
| `:tsid` | Tsid | pathTsid | 13 caracteres Base32 de Crockford |
| `:uuid` | Uuid | pathUuid | Hexadecimal 8-4-4-4-12, normalizado em minúsculas por text() |
| `:bool` | bool | pathBool | true ou false |
| `:int8` | int8 | pathInt8 | −128 a 127 |
| `:int32` | int32 | pathInt32 | −2147483648 a 2147483647 |
| `:float` ou `:float64` | Float64 | pathFloat64 | Decimal finito com fração e expoente opcionais |
| `:string` ou sem sufixo | string | pathString | Segmento não vazio |

A conversão decimal aceita sinal, ponto seguido por dígitos e expoente com e ou E. Limites de 64 bytes, 15 dígitos significativos e escala decimal efetiva de −308 a 308. O cálculo usa operações de Float64 e pode arredondar. Entradas fora dos limites podem corresponder à rota de texto.

Em adaptadores próprios, `request.bindString("price","2.5","float")` converte e armazena o valor. Sem o terceiro argumento o valor permanece textual. Um tipo desconhecido ou valor inválido devolve `false` sem adicionar um campo. O roteador limpa os valores no início de cada despacho. Consulte [Codecs.moi](tests/Codecs.moi).

### Criação de identificadores

```moi
let randomId = Uuid.create(UuidVersion.V4,0,random16)
let orderedId = Uuid.create(UuidVersion.V7,unixMs,random10)
let eventId = Ulid.create(unixMs,eventRandom10)
let sequenceId = Tsid.create(unixMs,node,counter)
```

Cada chamada devolve Option. Verifique a presença antes de usar `take()`. Todos os tipos oferecem `parse(text)` e `text()`. Use `id.isVersion(UuidVersion.V7)` para verificar a versão e a variante de um UUID recebido. A rota `:uuid` aceita qualquer versão no formato hexadecimal com hífens.

- [UUID conforme RFC 9562](https://www.rfc-editor.org/rfc/rfc9562.html) usa 16 bytes para V4 e ignora o tempo. V7 usa 10 bytes e 48 bits de milissegundos Unix. A biblioteca escreve os bits da versão e da variante.
- [ULID](https://github.com/ulid/spec) usa 48 bits de milissegundos Unix e 10 bytes aleatórios. O resultado contém 26 caracteres Base32 de Crockford.
- [TSID](https://github.com/f4b6a3/tsid-creator) usa 42 bits de milissegundos desde 2020-01-01 UTC, nó de 0 a 1023 e contador de 0 a 4095. O resultado contém 13 caracteres. O argumento unixMs sempre usa a época Unix. A aplicação deve coordenar nós e contadores para evitar repetir a mesma combinação no mesmo milissegundo.

Forneça novos bytes aleatórios de uma fonte segura da aplicação a cada criação de UUID ou ULID. Os arrays são `int32[]` com valores de 0 a 255. Entradas inválidas devolvem Option vazio. A criação não mantém estado global nem garante ordem entre IDs no mesmo milissegundo. Os vetores fixos de [Identifiers.moi](tests/Identifiers.moi) servem apenas para testes.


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

Use Router.handle para converter uma falha tipada em resposta HTTP. Use Router.register quando o handler já devolve Response.

```moi
func reject(req: HttpRequest): Result<Response,HttpError> {
    return Failure<HttpError>(HttpError(403,"private diagnostic"))
}
```

Registre com `router.handle("GET","/private",reject)`. O corpo devolvido contém apenas o status e o título. Os tipos HttpRequest, Response, Router, HttpError, Cookies e Headers ficam no mesmo pacote `mills.web`.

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

Na API de baixo nível, em três execuções alternadas após aquecimento, [Benchmark.moi](tests/Benchmark.moi) realizou 100 mil despachos POST em memória. A mediana de tempo real caiu de 2,82 s para 2,04 s no macOS ARM64 com Moil 0.0.0-dev e otimização speed. O teste reutiliza o pedido e cria uma resposta a cada chamada. Não inclui parsing de rede, TLS ou sockets.

## Ciclo de vida com mills.core

Router implementa mills.core.Component. Após instalar as rotas, registre o roteador em Application. A inicialização congela a tabela e a parada faz os despachos seguintes devolverem 503. O uso direto de dispatch continua inicializando o roteador no primeiro pedido.

```moi
let router = Router()
if !WebApplication.install(router) { return 1 }
let app = Application()
if !app.register(router) || !app.start() { return 2 }
// Execute o transporte HTTP aqui.
if !app.stop() { return 3 }
```
