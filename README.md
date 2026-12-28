# Mills HTTP

Pacote `mills.http`. Roteamento em memória por método e caminho exato, com Request e Response. Registre os handlers antes do primeiro dispatch. A tabela de rotas fica congelada no primeiro uso. Uma segunda tabela mantém a lista de métodos para respostas 405.

```moi
let router = Router()
router.on("GET","/health",(req: Request) -> Response.text(200,"ok"))
let reply = router.dispatch(Request("GET","/health","",HttpHeaders(),""))
```

O adaptador de transporte fornece caminho normalizado, query separada, HttpHeaders e corpo textual. Ele cuida de sockets, TLS, limites, enquadramento, validação do tráfego e serialização. O pacote não inicia um servidor. Os métodos aceitos usam letras maiúsculas. Registre HEAD explicitamente. O roteador evita corpo para HEAD e Response suprime o conteúdo de 204, 205 e 304. Response.json recebe JSON previamente codificado. Use uma instância por executor.

O exemplo opcional [Session.moi](example/Session.moi) combina cookies, JWT e falhas tipadas. Com mills-cookies, mills-jwt e mills-http-errors ao lado deste repositório, execute `(cd example && moil run Session.moi)`. Os testes e o pacote principal dependem apenas da biblioteca padrão.

## Compilar e testar

Use o SDK Moil com a biblioteca padrão instalada. O repositório é independente e contém o manifesto mpkg.

```sh
mkdir -p build
(cd tests && moil run Contracts.moi)
(cd compile && moil build Exports.moi --opt speed --emit-mon mills.http -o ../build/mills.http.mlbc)
```

[Licença Apache 2.0](LICENSE)

O microbenchmark em [Benchmark.moi](tests/Benchmark.moi) verifica o resultado de cada iteração em memória. Para medir a execução, compile em modo speed e cronometre o executável separadamente da compilação. Compare apenas execuções com o mesmo compilador, alvo e carga.
