# How to get Zurich certificates

Work machines (macOS) only. The bundle is written to `certificates/certs.pem` (git-ignored). `nu/work/env.nu` sets `SSL_CERT_FILE` and `REQUESTS_CA_BUNDLE` to it when it exists.

```shell
cd "$(git rev-parse --show-toplevel)/certificates"
security find-certificate -a -p /System/Library/Keychains/SystemRootCertificates.keychain > bundleCA.pem
security find-certificate -a -p /Library/Keychains/System.keychain > selfSignedCAbundle.pem
cat bundleCA.pem selfSignedCAbundle.pem > certs.pem
```

Open a new shell afterwards so the work env picks up the bundle.
