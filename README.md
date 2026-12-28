# Mills Cookies

Pacote `mills.cookies`. Integração com HttpHeaders da biblioteca padrão.

```moi
let id = Cookies.read(requestHeaders,"__Host-session")
let sent = Cookies.set(responseHeaders,"__Host-session",token,"Strict")
let cleared = Cookies.clear(responseHeaders,"legacy")
```

A leitura diferencia maiúsculas, ausência e valor vazio. Percorre os campos Cookie e rejeita nomes repetidos para a chave pedida. O limite de leitura é 8 KiB. A escrita aceita valores ASCII sem aspas e gera um Set-Cookie separado de até 4 KiB. A política fixa inclui Secure, HttpOnly, Path=/ e ausência de Domain. Escolha Strict, Lax ou None em SameSite. A expiração usa Max-Age=0. O pacote não armazena sessões nem implementa um navegador.

[Referência de Set-Cookie](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Set-Cookie)

## Compilar e testar

Use o SDK Moil com a biblioteca padrão instalada. O repositório é independente e contém o manifesto mpkg.

```sh
mkdir -p build
(cd tests && moil run Contracts.moi)
(cd compile && moil build Exports.moi --opt speed --emit-mon mills.cookies -o ../build/mills.cookies.mlbc)
```

[Licença Apache 2.0](LICENSE)
