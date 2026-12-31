# Changelog

## [0.2.2](https://github.com/open-feature/ruby-sdk-contrib/compare/openfeature-ofrep-provider/v0.2.1...openfeature-ofrep-provider/v0.2.2) (2026-12-31)


### 🐛 Bug Fixes

* **ofrep:** read camelCase errorCode and errorDetails from error responses ([#293](https://github.com/open-feature/ruby-sdk-contrib/issues/293)) ([ebaed14](https://github.com/open-feature/ruby-sdk-contrib/commit/ebaed14da7592e6bab827c43c1fc9660de4c695e))


### 🧹 Chore

* **deps:** lock file maintenance ([#356](https://github.com/open-feature/ruby-sdk-contrib/issues/356)) ([e00eda3](https://github.com/open-feature/ruby-sdk-contrib/commit/e00eda3dbef7dc982ce2712aa9038654527fc749))
* **deps:** lock file maintenance ([#445](https://github.com/open-feature/ruby-sdk-contrib/issues/445)) ([d5438d2](https://github.com/open-feature/ruby-sdk-contrib/commit/d5438d23674ed7fa510da8258976b3b2cadac796))
* **main:** release openfeature-go-feature-flag-provider 0.2.1 ([#344](https://github.com/open-feature/ruby-sdk-contrib/issues/344)) ([3ad5638](https://github.com/open-feature/ruby-sdk-contrib/commit/3ad56384c0557eca67e54c786c768b26226796b2))

## [0.2.1](https://github.com/open-feature/ruby-sdk-contrib/compare/openfeature-ofrep-provider/v0.2.0...openfeature-ofrep-provider/v0.2.1) (2026-11-28)


### 🐛 Bug Fixes

* repair failing CI on main (flagd, go-feature-flag, ofrep) ([#342](https://github.com/open-feature/ruby-sdk-contrib/issues/342)) ([87d3e42](https://github.com/open-feature/ruby-sdk-contrib/commit/87d3e420cf67674d7808499fb0c17ec1967c84ea))

## [0.2.0](https://github.com/open-feature/ruby-sdk-contrib/compare/openfeature-ofrep-provider/v0.1.2...openfeature-ofrep-provider/v0.2.0) (2026-11-21)


### ⚠ BREAKING CHANGES

* require Ruby >= 3.4 and test only on 3.4 and 4.0 ([#264](https://github.com/open-feature/ruby-sdk-contrib/issues/264))

### 🐛 Bug Fixes

* align rspec version constraints in flagsmith and ofrep providers ([#129](https://github.com/open-feature/ruby-sdk-contrib/issues/129)) ([7fe290e](https://github.com/open-feature/ruby-sdk-contrib/commit/7fe290ef986e3ac57898d7b8ea7016d73c5ac3ca))


### ✨ New Features

* support Ruby 3.3 (lower minimum from 3.4 to 3.3) ([#204](https://github.com/open-feature/ruby-sdk-contrib/issues/204)) ([295a34f](https://github.com/open-feature/ruby-sdk-contrib/commit/295a34f6d0bb4ff382362020a976ae0235e3ed53))


### 🧹 Chore

* **deps:** lock file maintenance ([#234](https://github.com/open-feature/ruby-sdk-contrib/issues/234)) ([402c691](https://github.com/open-feature/ruby-sdk-contrib/commit/402c6913534128605eb2bd4cad870c31cff2d7c0))
* **deps:** lock file maintenance ([#242](https://github.com/open-feature/ruby-sdk-contrib/issues/242)) ([788b51c](https://github.com/open-feature/ruby-sdk-contrib/commit/788b51c34300d0654fa837bfd15a86d56a7ac142))
* **deps:** lock file maintenance ([#248](https://github.com/open-feature/ruby-sdk-contrib/issues/248)) ([24d69f1](https://github.com/open-feature/ruby-sdk-contrib/commit/24d69f1ce10a461a9e86971ffa3d579394894145))
* **deps:** lock file maintenance ([#251](https://github.com/open-feature/ruby-sdk-contrib/issues/251)) ([a351265](https://github.com/open-feature/ruby-sdk-contrib/commit/a3512650043f83c8be7e224d9797c639ddc3a4f0))
* **deps:** lock file maintenance ([#259](https://github.com/open-feature/ruby-sdk-contrib/issues/259)) ([ffe7663](https://github.com/open-feature/ruby-sdk-contrib/commit/ffe7663ffef575202abe21b94f196076a49b3ad1))
* **deps:** lock file maintenance ([#277](https://github.com/open-feature/ruby-sdk-contrib/issues/277)) ([857f47f](https://github.com/open-feature/ruby-sdk-contrib/commit/857f47f679bfa29454dd899ef40040c08a69dd13))
* **deps:** lock file maintenance ([#284](https://github.com/open-feature/ruby-sdk-contrib/issues/284)) ([73f1ac8](https://github.com/open-feature/ruby-sdk-contrib/commit/73f1ac8372d698d0c913383b4c923b41620bc3be))
* **deps:** lock file maintenance ([#296](https://github.com/open-feature/ruby-sdk-contrib/issues/296)) ([1bb9318](https://github.com/open-feature/ruby-sdk-contrib/commit/1bb9318c57711d56913e6ce8a78ed3e83fe67a15))
* **deps:** update dependency openfeature-sdk to "~&gt; 0.8.0" ([#305](https://github.com/open-feature/ruby-sdk-contrib/issues/305)) ([df4567b](https://github.com/open-feature/ruby-sdk-contrib/commit/df4567b1c429824f4a53d35ec919417c150dbb3d))
* require Ruby &gt;= 3.4 and test only on 3.4 and 4.0 ([#264](https://github.com/open-feature/ruby-sdk-contrib/issues/264)) ([89489ce](https://github.com/open-feature/ruby-sdk-contrib/commit/89489ceb37f3d9dbebc29982a265bb7aeecc6af7))
* resolve open dependabot security alerts ([#180](https://github.com/open-feature/ruby-sdk-contrib/issues/180)) ([b96958f](https://github.com/open-feature/ruby-sdk-contrib/commit/b96958ffd4603caf8b64dcf432a729a44289afc0))
* resolve open dependabot security alerts ([#203](https://github.com/open-feature/ruby-sdk-contrib/issues/203)) ([a1ab3a3](https://github.com/open-feature/ruby-sdk-contrib/commit/a1ab3a38f8221ea822792f098c5213a071c01d68))


### 🚀 Performance

* freeze provider metadata so hooks skip the per-evaluation copy ([#274](https://github.com/open-feature/ruby-sdk-contrib/issues/274)) ([7a13862](https://github.com/open-feature/ruby-sdk-contrib/commit/7a138628c2b09e32631786669cfa3255b0ec4c40))


### 🛠️ Build

* **deps:** bump json from 2.21.1 to 2.21.2 in /providers/openfeature-ofrep-provider ([#201](https://github.com/open-feature/ruby-sdk-contrib/issues/201)) ([e8e3d04](https://github.com/open-feature/ruby-sdk-contrib/commit/e8e3d04dc3e2046429ec29f51fac8f764d4dac29))

## [0.1.2](https://github.com/open-feature/ruby-sdk-contrib/compare/openfeature-ofrep-provider/v0.1.1...openfeature-ofrep-provider/v0.1.2) (2026-03-18)


### 🐛 Bug Fixes

* **ofrep:** fix flaky rate limit test with date-based Retry-After ([#118](https://github.com/open-feature/ruby-sdk-contrib/issues/118)) ([0ecdf00](https://github.com/open-feature/ruby-sdk-contrib/commit/0ecdf003a9c1b3b2c5e4fcf853ccc3614355df94))

## [0.1.1](https://github.com/open-feature/ruby-sdk-contrib/compare/openfeature-ofrep-provider-v0.1.0...openfeature-ofrep-provider/v0.1.1) (2026-03-09)


### 🧹 Chore

* add conformance tests, SimpleCov, version standardization, and README improvements ([#95](https://github.com/open-feature/ruby-sdk-contrib/issues/95)) ([1c430a9](https://github.com/open-feature/ruby-sdk-contrib/commit/1c430a92041a7841ac01a2642a66376b8259acd2))
* improve repository maturity and contributor experience ([#91](https://github.com/open-feature/ruby-sdk-contrib/issues/91)) ([7e28025](https://github.com/open-feature/ruby-sdk-contrib/commit/7e280257e6f543bc46537f43aeac302be003b47b))

## Changelog
