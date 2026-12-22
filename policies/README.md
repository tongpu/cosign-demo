# Policy validation examples

## Validate images with the Sigstore policy-controller

1. Install the Sigstore policy-controller by installing the Helm chart: <https://github.com/sigstore/helm-charts/tree/main/charts/policy-controller>
2. Add the label `policy.sigstore.dev/include=true` to the namespace you want to protect
3. Configure a `ClusterImagePolicy` to only accept signed images from the `main` branch (e.g. [`gitlab-ClusterImagePolicy.yaml`](gitlab-ClusterImagePolicy.yaml) or [`github-ClusterImagePolicy.yaml`](github-ClusterImagePolicy.yaml))
4. Create a pod using an image built on `main` and it will be accepted
5. Create a pod using an image built on another branch and it will be denied

## Validate images with Kyverno

1. Install Kyverno by installing the Helm chart: <https://kyverno.io/docs/installation/installation/#helm-chart>
3. Configure a `ImageValidatingPolicy` to only accept signed images from the `main` branch (e.g. [`gitlab-ImageValidatingPolicy.yaml`](gitlab-ImageValidatingPolicy.yaml) or [`github-ImageValidatingPolicy.yaml`](github-ImageValidatingPolicy.yaml))
4. Create a pod using an image built on `main` and it will be accepted
5. Create a pod using an image built on another branch and it will be denied

## Validate RHHI base images with Conforma

The Conforma policy in [conforma/](conforma/) validates the Red Hat Hardened Images Python base images used in the [Dockerfile](../Dockerfile).
It is also used by the GitHub workflow in [`.github/workflows/docker-build.yml`](../.github/workflows/docker-build.yml) and can also be run locally:

```shell
ec validate image \
  --image registry.access.redhat.com/hi/python@sha256:d9f0b93870fd5db3be352b003e835c01b40c284ffacd7fa1e317d76605d2ce57 \
  --public-key <(curl -s https://security.access.redhat.com/data/63405576.txt) \
  --policy policies/conforma/redhat-hardened-images.yaml \
  --ignore-rekor
```

The policy checks that:

* the image signature and its SPDX SBOM attestation verify against the public Red Hat release key 3 (`https://security.access.redhat.com/data/63405576.txt`),
* the signed SPDX SBOM describes the image being validated and is supplied by Red Hat, and
* the image metadata (component, CPE, vendor, source repository) identifies it as an official Red Hat Hardened Image.

`--ignore-rekor` is required because Red Hat does not record these signatures in the public Rekor transparency log.

The images also carry a SLSA provenance attestation signed with the Konflux tenant key, which is published at <https://gitlab.com/redhat/hummingbird/containers/-/raw/main/ci/key.pub>.
It currently can't be verified with Conforma, since it fetches attestations via the OCI referrers API, but the SLSA provenance attestation is published using the old bundle format on `registry.access.redhat.com`.
It can be verified manually with cosign, by switching to the old bundle format:

```shell
cosign verify-attestation \
  --key https://gitlab.com/redhat/hummingbird/containers/-/raw/main/ci/key.pub \
  --new-bundle-format=false \
  --insecure-ignore-tlog \
  --type slsaprovenance \
  registry.access.redhat.com/hi/python@sha256:d9f0b93870fd5db3be352b003e835c01b40c284ffacd7fa1e317d76605d2ce57
```

For images built before a Konflux signing-key rotation, use the dated key file covering the image's build date from [`ci/keys/`](https://gitlab.com/redhat/hummingbird/containers/-/tree/main/ci/keys) instead of the current key.
