# Mills Headers

Pacote `mills.headers`. O índice por nome ASCII normalizado aponta para a primeira ocorrência. Uma cadeia por campo preserva a ordem das repetições sem concatenar Set-Cookie.

```moi
let fields = Headers()
fields.add("X-Request-ID","abc")
let id = fields.single("x-request-id","")
let ordered = fields.snapshot()
```

single devolve o fallback quando o campo está ausente ou é ambíguo. values percorre apenas as ocorrências desejadas. snapshot copia para HttpHeaders da biblioteca padrão. A validação de nomes e valores usa HttpHeaders.add. Limites por instância de 128 campos e 32 KiB, contando os separadores. A política de campos HTTP específicos e a validação do enquadramento pertencem ao transporte.

## Compilar e testar

Use o SDK Moil com a biblioteca padrão instalada. O repositório é independente e contém o manifesto mpkg.

```sh
mkdir -p build
(cd tests && moil run Contracts.moi)
(cd compile && moil build Exports.moi --opt speed --emit-mon mills.headers -o ../build/mills.headers.mlbc)
```

[Licença Apache 2.0](LICENSE)

O microbenchmark em [Benchmark.moi](tests/Benchmark.moi) verifica o resultado de cada iteração em memória. Para medir a execução, compile em modo speed e cronometre o executável separadamente da compilação. Compare apenas execuções com o mesmo compilador, alvo e carga.
