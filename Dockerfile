# syntax=docker/dockerfile:1
# Generic image for Agent Substrate actors running Claude Code: tools only, no
# account, profile or cluster. Configuration comes from the ActorTemplate's
# environment at start (bin/agent-init).
ARG AWS_CLI_VERSION=2.44.0
FROM docker.io/amazon/aws-cli:${AWS_CLI_VERSION} AS awscli

FROM docker.io/library/node:26-trixie-slim
ARG TARGETARCH
ARG KUBECTL_VERSION=v1.36.8
ARG GH_VERSION=2.107.0
ARG CLAUDE_CODE_VERSION=2.1.347

RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl git jq openssh-client ripgrep less unzip tini \
 && rm -rf /var/lib/apt/lists/*

# kubectl, checked against its published SHA-256.
RUN curl -fsSLo /usr/local/bin/kubectl "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/${TARGETARCH}/kubectl" \
 && echo "$(curl -fsSL "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/${TARGETARCH}/kubectl.sha256")  /usr/local/bin/kubectl" | sha256sum -c - \
 && chmod 0755 /usr/local/bin/kubectl

# gh, checked against the release's checksum file.
RUN cd /tmp \
 && f="gh_${GH_VERSION}_linux_${TARGETARCH}.tar.gz" \
 && curl -fsSLO "https://github.com/cli/cli/releases/download/v${GH_VERSION}/${f}" \
 && curl -fsSL "https://github.com/cli/cli/releases/download/v${GH_VERSION}/gh_${GH_VERSION}_checksums.txt" | grep " ${f}\$" | sha256sum -c - \
 && tar -xzf "${f}" \
 && install -m 0755 "gh_${GH_VERSION}_linux_${TARGETARCH}/bin/gh" /usr/local/bin/gh \
 && rm -rf /tmp/gh_*

# AWS CLI v2 from AWS's own image.
COPY --from=awscli /usr/local/aws-cli /usr/local/aws-cli
RUN ln -s /usr/local/aws-cli/v2/current/bin/aws /usr/local/bin/aws \
 && ln -s /usr/local/aws-cli/v2/current/bin/aws_completer /usr/local/bin/aws_completer

RUN npm install -g "@anthropic-ai/claude-code@${CLAUDE_CODE_VERSION}" \
 && npm cache clean --force

COPY --chmod=0755 bin/ /usr/local/bin/

# The node image's user 1000 ("node") becomes "agent".
RUN usermod -l agent -d /home/agent -m node && groupmod -n agent node
USER agent
WORKDIR /home/agent
ENV HOME=/home/agent \
    DISABLE_AUTOUPDATER=1 \
    CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1

ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/agent-init"]
CMD ["bash"]
