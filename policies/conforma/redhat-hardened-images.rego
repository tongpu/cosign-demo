# Conforma policy rules for Red Hat Hardened Images (RHHI, "Project Hummingbird").
#
# These rules validate the supply chain evidence that Red Hat publishes for
# hardened images in registry.access.redhat.com/hi:
#
#   1. The image signature is verified with the public key passed to
#      `ec validate image --public-key` (Red Hat release key 3, see
#      https://security.access.redhat.com/data/63405576.txt). Conforma only
#      exposes attestations that passed signature verification, so any
#      attestation inspected below is known to be authentic.
#   2. A signed SPDX SBOM attestation is present and matches the image digest.
#   3. The image metadata identifies it as an official Red Hat Hardened Image.
#
# Note: Red Hat also publishes a SLSA provenance attestation for these images.
# It is signed with the Konflux tenant key, published at
# https://gitlab.com/redhat/hummingbird/containers/-/raw/main/ci/key.pub, and
# verifiable with `cosign verify-attestation --new-bundle-format=false`. It is
# deliberately not used by this policy because conforma fetches attestations
# via the OCI referrers API, where that verification fails on
# registry.access.redhat.com. See the accompanying
# redhat-hardened-images.yaml for usage.
package redhat_hardened_images

import future.keywords.contains
import future.keywords.if
import future.keywords.in

# The upstream source repository of Red Hat Hardened Images.
hardened_images_source := "https://gitlab.com/redhat/hummingbird/containers"

# The image digest of the image currently being validated, without algorithm
# prefix, e.g. "d9f0b93870fd5db3be352b003e835c01b40c284ffacd7fa1e317d76605d2ce57".
image_digest := digest if {
	ref := split(input.image.ref, "@")
	digest := split(ref[1], ":")[1]
}

image_labels := object.get(input.image.config, "Labels", {})

# A signature-verified SPDX SBOM attestation is present.
sbom_present if {
	some attestation in input.attestations
	attestation.statement.predicateType == "https://spdx.dev/Document"
}

# The SPDX SBOM packages describing the image being validated, i.e. the
# packages whose SHA256 checksum matches the digest of the validated image.
sbom_image_packages contains pkg if {
	some attestation in input.attestations
	attestation.statement.predicateType == "https://spdx.dev/Document"
	some pkg in attestation.statement.predicate.packages
	some checksum in pkg.checksums
	checksum.algorithm == "SHA256"
	checksum.checksumValue == image_digest
}

# METADATA
# title: SPDX SBOM attestation found
# description: >-
#   Verify a signature-verified SPDX SBOM attestation is attached to the image.
#   Conforma only exposes attestations whose signature was verified with the
#   provided Red Hat public key, so this also proves the SBOM is authentic.
# custom:
#   short_name: spdx_sbom_found
#   failure_msg: No signed SPDX SBOM attestation found
#   solution: >-
#     Use an official Red Hat Hardened Image from registry.access.redhat.com/hi
#     and verify with the Red Hat public key from
#     https://security.access.redhat.com/data/63405576.txt.
deny contains result if {
	not sbom_present
	result := {
		"code": "redhat_hardened_images.spdx_sbom_found",
		"msg": "No signed SPDX SBOM attestation found",
	}
}

# METADATA
# title: SPDX SBOM matches image
# description: >-
#   Verify the SPDX SBOM attestation actually describes the image being
#   validated by requiring the image digest as a package checksum.
# custom:
#   short_name: spdx_sbom_matches_image
#   failure_msg: The signed SPDX SBOM attestation does not describe image %q
#   solution: >-
#     Use an official Red Hat Hardened Image from registry.access.redhat.com/hi.
deny contains result if {
	sbom_present
	count(sbom_image_packages) == 0
	result := {
		"code": "redhat_hardened_images.spdx_sbom_matches_image",
		"msg": sprintf("The signed SPDX SBOM attestation does not describe image %s", [input.image.ref]),
	}
}

# METADATA
# title: SPDX SBOM supplied by Red Hat
# description: >-
#   Verify the SPDX SBOM package describing the image declares Red Hat as its
#   supplier.
# custom:
#   short_name: spdx_supplier
#   failure_msg: The SPDX SBOM package %s has supplier %q, not Red Hat
#   solution: >-
#     Use an official Red Hat Hardened Image from registry.access.redhat.com/hi.
deny contains result if {
	some pkg in sbom_image_packages
	supplier := object.get(pkg, "supplier", "")
	supplier != "Organization: Red Hat"
	result := {
		"code": "redhat_hardened_images.spdx_supplier",
		"msg": sprintf("The SPDX SBOM package %s has supplier %q, not \"Organization: Red Hat\"", [pkg.name, supplier]),
	}
}

# METADATA
# title: SPDX SBOM version supported
# description: >-
#   Verify the SPDX SBOM uses a supported SPDX specification version.
# custom:
#   short_name: spdx_version
#   failure_msg: The SPDX SBOM version %q is not supported
#   solution: >-
#     Use an official Red Hat Hardened Image from registry.access.redhat.com/hi.
deny contains result if {
	some attestation in input.attestations
	attestation.statement.predicateType == "https://spdx.dev/Document"
	version := attestation.statement.predicate.spdxVersion
	not version in {"SPDX-2.2", "SPDX-2.3"}
	result := {
		"code": "redhat_hardened_images.spdx_version",
		"msg": sprintf("The SPDX SBOM version %q is not supported", [version]),
	}
}

# METADATA
# title: Image is a Red Hat Hardened Image
# description: >-
#   Verify the image metadata identifies it as a Red Hat Hardened Image
#   (Project Hummingbird) via its Red Hat component and CPE labels.
# custom:
#   short_name: image_is_hardened
#   failure_msg: Image is not labelled as a Red Hat Hardened Image
#   solution: >-
#     Use an official Red Hat Hardened Image from registry.access.redhat.com/hi.
deny contains result if {
	object.get(image_labels, "com.redhat.component", "") != "hummingbird"
	result := {
		"code": "redhat_hardened_images.image_is_hardened",
		"msg": sprintf("Image component label is %q, not \"hummingbird\"", [object.get(image_labels, "com.redhat.component", "")]),
	}
}

# METADATA
# title: Image CPE is from Red Hat
# description: >-
#   Verify the image declares a Red Hat CPE (Common Product Enumeration).
# custom:
#   short_name: image_cpe
#   failure_msg: Image CPE %q is not a Red Hat CPE
#   solution: >-
#     Use an official Red Hat Hardened Image from registry.access.redhat.com/hi.
deny contains result if {
	cpe := object.get(image_labels, "cpe", "")
	not startswith(cpe, "cpe:/a:redhat:")
	result := {
		"code": "redhat_hardened_images.image_cpe",
		"msg": sprintf("Image CPE %q is not a Red Hat CPE", [cpe]),
	}
}

# METADATA
# title: Image vendor is Red Hat
# description: >-
#   Verify the image declares Red Hat as its vendor.
# custom:
#   short_name: image_vendor
#   failure_msg: Image vendor %q is not Red Hat Inc
#   solution: >-
#     Use an official Red Hat Hardened Image from registry.access.redhat.com/hi.
deny contains result if {
	vendor := object.get(image_labels, "vendor", "")
	vendor != "Red Hat, Inc."
	result := {
		"code": "redhat_hardened_images.image_vendor",
		"msg": sprintf("Image vendor is %q, not \"Red Hat, Inc.\"", [vendor]),
	}
}

# METADATA
# title: Image source is the Hardened Images repository
# description: >-
#   Verify the image declares the official Red Hat Hardened Images source
#   repository.
# custom:
#   short_name: image_source
#   failure_msg: Image source is %q, not the official Hardened Images repository
#   solution: >-
#     Use an official Red Hat Hardened Image from registry.access.redhat.com/hi.
deny contains result if {
	source := object.get(image_labels, "org.opencontainers.image.source", "")
	source != hardened_images_source
	result := {
		"code": "redhat_hardened_images.image_source",
		"msg": sprintf("Image source is %q, not %q", [source, hardened_images_source]),
	}
}
