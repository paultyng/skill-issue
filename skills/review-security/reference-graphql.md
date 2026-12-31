# GraphQL Security Reference

Applies only when GraphQL is in scope: schema files (`*.graphql`, `*.gql`, `schema.graphqls`), or a GraphQL server library in a manifest or import (gqlgen, graphql-go, graphql-java, Apollo Server, GraphQL Yoga, Mercurius, Strawberry, Graphene, Ariadne, Hot Chocolate, graphql-ruby). Report findings under the OWASP category named in each bullet.

## Checks

- MEDIUM (A06): no query depth limit, and no cost or complexity limit. List fields without a maximum page size count against cost.
- MEDIUM (A06): no execution timeout at the resolver or query level. An HTTP server timeout alone does not stop resolver work.
- MEDIUM (A02): introspection, GraphiQL, or another schema explorer reachable without authentication on any deployed environment, staging included. Enable it only on an explicit local or test setting; a check that disables it only for production leaves staging open. Field suggestions in error messages ("Did you mean ...") leak the schema the same way.
- HIGH (A01): a reachable path returns data the caller is not authorized to see, because authorization runs only on the root query or mutation and not on each object type or field. A `node(id:)` / `nodes(ids:)` lookup that skips the typed query's check is the same finding.
- MEDIUM (A01): authorization only at the root, where every current field is safe for any authenticated caller. The next protected field inherits no check.
- MEDIUM (A06): rate limiting by HTTP request count only. Limit per operation and per object requested; one request can carry many operations.
- MEDIUM (A06): batching and aliases unlimited. Cap operations per request and aliases per query.
- MEDIUM (A07): a sensitive operation (login, OTP verification, password reset, token lookup) that can run more than once per request through batching or aliases.
- MEDIUM (A06): a public or first-party-only API that accepts arbitrary queries. Use persisted queries or an operation allowlist where the clients are known.
- Not a finding: introspection enabled in a local or test environment only.

Source: [OWASP GraphQL Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/GraphQL_Cheat_Sheet.html), [GraphQL security](https://graphql.org/learn/security/).
