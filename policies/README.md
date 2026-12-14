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
