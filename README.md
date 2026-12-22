# Cosign demo

This repository builds a simple Python Flask based demo application and signs the built container image using cosign.

The GitLab CI/CD instructions in `.gitlab-ci.yml` are based on a blog post from GitLab: <https://about.gitlab.com/blog/annotate-container-images-with-build-provenance-using-cosign-in-gitlab-ci-cd/>
The GitHub workflows in `.github/workflows` are based on the GitHub Actions documentation: <https://docs.github.com/en/actions/how-tos/secure-your-work/use-artifact-attestations/increase-security-rating>

## Policy validation examples

Examples for how to configure policy validation for images being built on either GitHub or GitLab can be found in [policies](/policies).
Currently the folder contains examples for [Kyverno](https://kyverno.io/) and [Sigstore Kubernetes Policy Controller](https://docs.sigstore.dev/policy-controller/overview/)

## Update pylock.toml

Since `pylock.toml` can't be updated by Dependabot yet (see [issue](https://github.com/dependabot/dependabot-core/issues/12094)) here are the instructions to updating it manually.

```shell
pip lock -r requirements.txt
```

## License

This repository is licensed under MIT.
