# Agent image for Agent Substrate

A generic container image for [Agent Substrate](https://github.com/agent-substrate/substrate)
actors that run Claude Code against cloud accounts and Kubernetes clusters.
It holds **tools only**: no account, profile, cluster or credential. Each
actor's configuration comes from its ActorTemplate's environment.

| Tool | Version |
|---|---|
| Claude Code | `CLAUDE_CODE_VERSION` in the Dockerfile |
| AWS CLI v2 | from AWS's `amazon/aws-cli` image |
| kubectl | checked against its published SHA-256 |
| gh | checked against the release's checksum file |
| git, jq, ripgrep, curl, openssh-client | Debian trixie |

User `agent` (uid 1000), home `/home/agent`, entrypoint `tini` then
`agent-init`.

## Configuration

`agent-init` writes `~/.aws/config` at start from:

| Variable | Meaning |
|---|---|
| `AGENT_AWS_ACCOUNTS` | space-separated `<account>[:<region>[:<eks-cluster>]]` |
| `AGENT_AWS_REGION` | default region, `eu-west-3` |
| `SUBSTRATE_AWS_BROKER` | broker URL, default `http://aws-broker.ate-system.svc.cluster.local` |

Each account becomes a profile whose credentials come from
[substrate-aws-broker](https://github.com/KamorionLabs/substrate-aws-broker)
(`credential_process`): the actor never holds a key. The first account is the
default `AWS_PROFILE`. For an account with an EKS cluster, run
`agent-kubeconfig` once to add a kubeconfig context named after the account.

Nothing is fetched at start, so an actor starts without network.

The actor's EgressPolicy must allow the broker (with an `actorJwt` entry) and,
by `tlsPassthrough`, `sts.<region>.amazonaws.com`, `eks.<region>.amazonaws.com`
and each cluster's API endpoint.

## Image

`ghcr.io/kamorionlabs/substrate-agent-image`, amd64 and arm64, with SBOM and
provenance, signed keylessly with cosign on each `v*` tag. CI builds both
architectures and smoke-tests the tools on every pull request.

## License

Apache-2.0.
