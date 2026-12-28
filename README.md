# Mills HTTP Errors

Pacote `mills.http.errors`. Em Moi, propague a falha com Result e trate-a uma vez na borda HTTP.

```moi
func requireUser(found: bool): Result<void,HttpError> {
    if !found { return Failure<HttpError>(HttpError(404,"user lookup failed")) }
    return Success<void>()
}
```

code aceita 400 a 599 e converte valores inválidos em 500. message contém o diagnóstico interno. problem emite JSON com status e título públicos fixos. headers retorna Content-Type application/problem+json, Cache-Control no-store e desafio Bearer para 401. O adaptador pode acrescentar outros campos específicos, como Allow em uma resposta 405. Nunca exponha message ao cliente.

## Compilar e testar

Use o SDK Moil com a biblioteca padrão instalada. O repositório é independente e contém o manifesto mpkg.

```sh
mkdir -p build
(cd tests && moil run Contracts.moi)
(cd compile && moil build Exports.moi --opt speed --emit-mon mills.http.errors -o ../build/mills.http.errors.mlbc)
```

[Licença Apache 2.0](LICENSE)
