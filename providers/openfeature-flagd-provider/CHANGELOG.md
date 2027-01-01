# Changelog

## [0.2.6](https://github.com/open-feature/ruby-sdk-contrib/compare/openfeature-flagd-provider/v0.2.5...openfeature-flagd-provider/v0.2.6) (2026-12-31)


### 🐛 Bug Fixes

* **flagd:** map gRPC status codes to the correct error codes ([#384](https://github.com/open-feature/ruby-sdk-contrib/issues/384)) ([f09265a](https://github.com/open-feature/ruby-sdk-contrib/commit/f09265ab34af7b6f1118e0d21131f3e9c9991c61))

## [0.2.5](https://github.com/open-feature/ruby-sdk-contrib/compare/openfeature-flagd-provider/v0.2.4...openfeature-flagd-provider/v0.2.5) (2026-12-30)


### 🧹 Chore

* **deps:** lock file maintenance ([#445](https://github.com/open-feature/ruby-sdk-contrib/issues/445)) ([d5438d2](https://github.com/open-feature/ruby-sdk-contrib/commit/d5438d23674ed7fa510da8258976b3b2cadac796))
* **deps:** update dependency ruby to v4.1.0 ([#444](https://github.com/open-feature/ruby-sdk-contrib/issues/444)) ([a6dc57b](https://github.com/open-feature/ruby-sdk-contrib/commit/a6dc57b207b7f7ddc0f946d8fcaaccefc04048c2))

## [0.2.4](https://github.com/open-feature/ruby-sdk-contrib/compare/openfeature-flagd-provider/v0.2.3...openfeature-flagd-provider/v0.2.4) (2026-12-24)


### 🧹 Chore

* **deps:** update ghcr.io/open-feature/flagd docker tag to v0.20.0 ([#433](https://github.com/open-feature/ruby-sdk-contrib/issues/433)) ([a846424](https://github.com/open-feature/ruby-sdk-contrib/commit/a8464244317a596af163481edfce3965c9f07e0a))

## [0.2.3](https://github.com/open-feature/ruby-sdk-contrib/compare/openfeature-flagd-provider/v0.2.2...openfeature-flagd-provider/v0.2.3) (2026-12-10)


### 🐛 Bug Fixes

* **flagd:** don't mutate the caller's evaluation context ([#382](https://github.com/open-feature/ruby-sdk-contrib/issues/382)) ([137cc09](https://github.com/open-feature/ruby-sdk-contrib/commit/137cc09c682721a893c6cc2d2ffb05a902449735))
* **flagd:** use the code default only when there's no value, and return flag metadata ([#401](https://github.com/open-feature/ruby-sdk-contrib/issues/401)) ([be49af9](https://github.com/open-feature/ruby-sdk-contrib/commit/be49af9f099c84d9bca30c35e04f0976bee56191))


### ✨ New Features

* **flagd:** add keep_alive_time_ms option ([#386](https://github.com/open-feature/ruby-sdk-contrib/issues/386)) ([23c43a3](https://github.com/open-feature/ruby-sdk-contrib/commit/23c43a3826f2ab5157a610cbfe1970840d9ae359))
* **flagd:** populate flag metadata ([#391](https://github.com/open-feature/ruby-sdk-contrib/issues/391)) ([9d89986](https://github.com/open-feature/ruby-sdk-contrib/commit/9d899869fcccaeb27b2bf693662b4be5174d38c7))


### 🧹 Chore

* **deps:** lock file maintenance ([#356](https://github.com/open-feature/ruby-sdk-contrib/issues/356)) ([e00eda3](https://github.com/open-feature/ruby-sdk-contrib/commit/e00eda3dbef7dc982ce2712aa9038654527fc749))
* **deps:** update dependency grpc to v1.86.0 ([#387](https://github.com/open-feature/ruby-sdk-contrib/issues/387)) ([7dae1d3](https://github.com/open-feature/ruby-sdk-contrib/commit/7dae1d3100d928db2a4374df8522f56c2fecf4ef))
* **deps:** update dependency grpc-tools to v1.86.0 ([#388](https://github.com/open-feature/ruby-sdk-contrib/issues/388)) ([18ea895](https://github.com/open-feature/ruby-sdk-contrib/commit/18ea895a485c07a99ee439de883697f88799bb88))
* **main:** release openfeature-go-feature-flag-provider 0.2.1 ([#344](https://github.com/open-feature/ruby-sdk-contrib/issues/344)) ([3ad5638](https://github.com/open-feature/ruby-sdk-contrib/commit/3ad56384c0557eca67e54c786c768b26226796b2))


### 📚 Documentation

* **flagd:** fix README configuration examples ([#383](https://github.com/open-feature/ruby-sdk-contrib/issues/383)) ([d72018a](https://github.com/open-feature/ruby-sdk-contrib/commit/d72018a583d9d2c79e6355f026b4d3677b7cdf98))

## [0.2.2](https://github.com/open-feature/ruby-sdk-contrib/compare/openfeature-flagd-provider/v0.2.1...openfeature-flagd-provider/v0.2.2) (2026-11-28)


### 🐛 Bug Fixes

* repair failing CI on main (flagd, go-feature-flag, ofrep) ([#342](https://github.com/open-feature/ruby-sdk-contrib/issues/342)) ([87d3e42](https://github.com/open-feature/ruby-sdk-contrib/commit/87d3e420cf67674d7808499fb0c17ec1967c84ea))


### 🧹 Chore

* **deps:** update dependency grpc to v1.85.4 ([#338](https://github.com/open-feature/ruby-sdk-contrib/issues/338)) ([04b33eb](https://github.com/open-feature/ruby-sdk-contrib/commit/04b33eb564fee4706d6fb447d06c31805c900e13))
* **deps:** update dependency grpc-tools to v1.85.4 ([#339](https://github.com/open-feature/ruby-sdk-contrib/issues/339)) ([840d91c](https://github.com/open-feature/ruby-sdk-contrib/commit/840d91cab6db75b3788fd0bbe24a644045358425))
* **deps:** update dependency openfeature-sdk to "~&gt; 0.8.0" ([#305](https://github.com/open-feature/ruby-sdk-contrib/issues/305)) ([df4567b](https://github.com/open-feature/ruby-sdk-contrib/commit/df4567b1c429824f4a53d35ec919417c150dbb3d))
* **deps:** update dependency rspec to "~&gt; 3.13.0" ([#306](https://github.com/open-feature/ruby-sdk-contrib/issues/306)) ([53ac7a3](https://github.com/open-feature/ruby-sdk-contrib/commit/53ac7a3ab73f62312646aa760e626edce8c7e4ff))
* **deps:** update dependency ruby to v4.0.10 ([#320](https://github.com/open-feature/ruby-sdk-contrib/issues/320)) ([3ba6f84](https://github.com/open-feature/ruby-sdk-contrib/commit/3ba6f84b07a0eaa56fadc9fae95dd2fd0dd12a3b))
* **deps:** update ghcr.io/open-feature/flagd docker tag to v0.19.0 ([#317](https://github.com/open-feature/ruby-sdk-contrib/issues/317)) ([48388e2](https://github.com/open-feature/ruby-sdk-contrib/commit/48388e2f4095546a23845f4fc528ec07d334f4c4))

## [0.2.1](https://github.com/open-feature/ruby-sdk-contrib/compare/openfeature-flagd-provider/v0.2.0...openfeature-flagd-provider/v0.2.1) (2026-11-09)


### 🧹 Chore

* **deps:** lock file maintenance ([#296](https://github.com/open-feature/ruby-sdk-contrib/issues/296)) ([1bb9318](https://github.com/open-feature/ruby-sdk-contrib/commit/1bb9318c57711d56913e6ce8a78ed3e83fe67a15))

## [0.2.0](https://github.com/open-feature/ruby-sdk-contrib/compare/openfeature-flagd-provider/v0.1.7...openfeature-flagd-provider/v0.2.0) (2026-11-02)


### ⚠ BREAKING CHANGES

* require Ruby >= 3.4 and test only on 3.4 and 4.0 ([#264](https://github.com/open-feature/ruby-sdk-contrib/issues/264))
* **flagd:** migrate provider to evaluation.v2 RPCs ([#263](https://github.com/open-feature/ruby-sdk-contrib/issues/263))

### 🐛 Bug Fixes

* **flagd-provider:** update fractional targeting test expectations for flagd v0.15.4 ([#166](https://github.com/open-feature/ruby-sdk-contrib/issues/166)) ([f3ea5cb](https://github.com/open-feature/ruby-sdk-contrib/commit/f3ea5cbd372b11942109c1ed1577d8bb2f577711))


### ✨ New Features

* **flagd:** migrate provider to evaluation.v2 RPCs ([#263](https://github.com/open-feature/ruby-sdk-contrib/issues/263)) ([340482b](https://github.com/open-feature/ruby-sdk-contrib/commit/340482bbacefe9c3dd04fc848ebc3579bb1a9dcf))
* support Ruby 3.3 (lower minimum from 3.4 to 3.3) ([#204](https://github.com/open-feature/ruby-sdk-contrib/issues/204)) ([295a34f](https://github.com/open-feature/ruby-sdk-contrib/commit/295a34f6d0bb4ff382362020a976ae0235e3ed53))


### 🧹 Chore

* add e2e test suite ([#211](https://github.com/open-feature/ruby-sdk-contrib/issues/211)) ([c36b372](https://github.com/open-feature/ruby-sdk-contrib/commit/c36b37234b756fd1111f7e042202ab0be6d1616e))
* **deps:** lock file maintenance ([#234](https://github.com/open-feature/ruby-sdk-contrib/issues/234)) ([402c691](https://github.com/open-feature/ruby-sdk-contrib/commit/402c6913534128605eb2bd4cad870c31cff2d7c0))
* **deps:** lock file maintenance ([#242](https://github.com/open-feature/ruby-sdk-contrib/issues/242)) ([788b51c](https://github.com/open-feature/ruby-sdk-contrib/commit/788b51c34300d0654fa837bfd15a86d56a7ac142))
* **deps:** lock file maintenance ([#248](https://github.com/open-feature/ruby-sdk-contrib/issues/248)) ([24d69f1](https://github.com/open-feature/ruby-sdk-contrib/commit/24d69f1ce10a461a9e86971ffa3d579394894145))
* **deps:** lock file maintenance ([#251](https://github.com/open-feature/ruby-sdk-contrib/issues/251)) ([a351265](https://github.com/open-feature/ruby-sdk-contrib/commit/a3512650043f83c8be7e224d9797c639ddc3a4f0))
* **deps:** lock file maintenance ([#259](https://github.com/open-feature/ruby-sdk-contrib/issues/259)) ([ffe7663](https://github.com/open-feature/ruby-sdk-contrib/commit/ffe7663ffef575202abe21b94f196076a49b3ad1))
* **deps:** lock file maintenance ([#277](https://github.com/open-feature/ruby-sdk-contrib/issues/277)) ([857f47f](https://github.com/open-feature/ruby-sdk-contrib/commit/857f47f679bfa29454dd899ef40040c08a69dd13))
* **deps:** lock file maintenance ([#284](https://github.com/open-feature/ruby-sdk-contrib/issues/284)) ([73f1ac8](https://github.com/open-feature/ruby-sdk-contrib/commit/73f1ac8372d698d0c913383b4c923b41620bc3be))
* **deps:** pin dependencies ([#221](https://github.com/open-feature/ruby-sdk-contrib/issues/221)) ([6c727e5](https://github.com/open-feature/ruby-sdk-contrib/commit/6c727e5a4f9fa47140d0057fbb567405c9bd2adb))
* **deps:** update dependency ruby to v4 ([#124](https://github.com/open-feature/ruby-sdk-contrib/issues/124)) ([f6fdaf6](https://github.com/open-feature/ruby-sdk-contrib/commit/f6fdaf6c304f730960e379ec7042657916a7ae44))
* **deps:** update dependency ruby to v4.0.3 ([#161](https://github.com/open-feature/ruby-sdk-contrib/issues/161)) ([538486e](https://github.com/open-feature/ruby-sdk-contrib/commit/538486e8b6a42979c35a251f12e94292f412f8a0))
* **deps:** update dependency ruby to v4.0.4 ([#170](https://github.com/open-feature/ruby-sdk-contrib/issues/170)) ([0bde1a8](https://github.com/open-feature/ruby-sdk-contrib/commit/0bde1a85b475764deb22b56d34e1e333a809ec37))
* **deps:** update dependency ruby to v4.0.5 ([#173](https://github.com/open-feature/ruby-sdk-contrib/issues/173)) ([d410cee](https://github.com/open-feature/ruby-sdk-contrib/commit/d410ceeed7c77ea2626d009c052ed53d2621e511))
* **deps:** update dependency ruby to v4.0.6 ([#194](https://github.com/open-feature/ruby-sdk-contrib/issues/194)) ([c786a79](https://github.com/open-feature/ruby-sdk-contrib/commit/c786a7972924b7feee9321fd20062bb17ca2caea))
* **deps:** update dependency ruby to v4.0.7 ([#219](https://github.com/open-feature/ruby-sdk-contrib/issues/219)) ([74e1acb](https://github.com/open-feature/ruby-sdk-contrib/commit/74e1acb0bab6d20d74107da95a6472daff0c0da4))
* **deps:** update dependency ruby to v4.0.8 ([#272](https://github.com/open-feature/ruby-sdk-contrib/issues/272)) ([003d193](https://github.com/open-feature/ruby-sdk-contrib/commit/003d193e84e4c27639405d2cfe83680f0aa0c21b))
* **deps:** update dependency ruby to v4.0.9 ([#276](https://github.com/open-feature/ruby-sdk-contrib/issues/276)) ([feaca24](https://github.com/open-feature/ruby-sdk-contrib/commit/feaca24ef5f68442132750137c73a49780eabc3a))
* **deps:** update ghcr.io/open-feature/flagd docker tag to v0.14.3 ([#120](https://github.com/open-feature/ruby-sdk-contrib/issues/120)) ([eed7fbd](https://github.com/open-feature/ruby-sdk-contrib/commit/eed7fbd9c72c4947d99c896ad6c170b093061ff6))
* **deps:** update ghcr.io/open-feature/flagd docker tag to v0.14.4 ([#137](https://github.com/open-feature/ruby-sdk-contrib/issues/137)) ([85d0c36](https://github.com/open-feature/ruby-sdk-contrib/commit/85d0c36f1b7c4fd891a443a8f8e22829cea15715))
* **deps:** update ghcr.io/open-feature/flagd docker tag to v0.14.5 ([#143](https://github.com/open-feature/ruby-sdk-contrib/issues/143)) ([cc3f37a](https://github.com/open-feature/ruby-sdk-contrib/commit/cc3f37a39445e34ecb982aa077af83285514b444))
* **deps:** update ghcr.io/open-feature/flagd docker tag to v0.15.0 ([#144](https://github.com/open-feature/ruby-sdk-contrib/issues/144)) ([c35eaf7](https://github.com/open-feature/ruby-sdk-contrib/commit/c35eaf7232ff220f713fbfadf82677307c6dad16))
* **deps:** update ghcr.io/open-feature/flagd docker tag to v0.15.1 ([#147](https://github.com/open-feature/ruby-sdk-contrib/issues/147)) ([f52786c](https://github.com/open-feature/ruby-sdk-contrib/commit/f52786c794e01578f544c5803a5b20206f64a5bc))
* **deps:** update ghcr.io/open-feature/flagd docker tag to v0.15.2 ([#153](https://github.com/open-feature/ruby-sdk-contrib/issues/153)) ([0d0a63f](https://github.com/open-feature/ruby-sdk-contrib/commit/0d0a63ff08275529c697e7a7a3f752eb104c6f15))
* **deps:** update ghcr.io/open-feature/flagd docker tag to v0.15.3 ([#156](https://github.com/open-feature/ruby-sdk-contrib/issues/156)) ([3bab478](https://github.com/open-feature/ruby-sdk-contrib/commit/3bab478d09eac169c9dfae558cf1b43ea4a7eb0b))
* **deps:** update ghcr.io/open-feature/flagd docker tag to v0.15.4 ([#157](https://github.com/open-feature/ruby-sdk-contrib/issues/157)) ([9525476](https://github.com/open-feature/ruby-sdk-contrib/commit/9525476382a5ea03d617e9713a1843679e296fdd))
* **deps:** update ghcr.io/open-feature/flagd docker tag to v0.15.5 ([#168](https://github.com/open-feature/ruby-sdk-contrib/issues/168)) ([3fb40ce](https://github.com/open-feature/ruby-sdk-contrib/commit/3fb40ce1f97c6a5cefbf3ca89866ceb0d11287ea))
* **deps:** update ghcr.io/open-feature/flagd docker tag to v0.15.7 ([#178](https://github.com/open-feature/ruby-sdk-contrib/issues/178)) ([b5aacb4](https://github.com/open-feature/ruby-sdk-contrib/commit/b5aacb46d7cafc2bd49c8850d2001a35b355c6d6))
* **deps:** update ghcr.io/open-feature/flagd docker tag to v0.16.0 ([#181](https://github.com/open-feature/ruby-sdk-contrib/issues/181)) ([38973ba](https://github.com/open-feature/ruby-sdk-contrib/commit/38973ba94ce78bd2173c901ee821a0beb75a08f2))
* **deps:** update ghcr.io/open-feature/flagd docker tag to v0.16.1 ([#197](https://github.com/open-feature/ruby-sdk-contrib/issues/197)) ([305e086](https://github.com/open-feature/ruby-sdk-contrib/commit/305e08657c526b117cdee62d5b871d284e4e786b))
* **deps:** update ghcr.io/open-feature/flagd docker tag to v0.16.2 ([#207](https://github.com/open-feature/ruby-sdk-contrib/issues/207)) ([19af251](https://github.com/open-feature/ruby-sdk-contrib/commit/19af251c6049ba3f9be20862be69492a96801273))
* **deps:** update ghcr.io/open-feature/flagd docker tag to v0.16.3 ([#217](https://github.com/open-feature/ruby-sdk-contrib/issues/217)) ([32d368f](https://github.com/open-feature/ruby-sdk-contrib/commit/32d368f358638835833eef0826aeacf3b94309f9))
* **deps:** update ghcr.io/open-feature/flagd docker tag to v0.17.0 ([#239](https://github.com/open-feature/ruby-sdk-contrib/issues/239)) ([a9ebd8d](https://github.com/open-feature/ruby-sdk-contrib/commit/a9ebd8dae98bb48ca09358af5c9700a8095e59f5))
* **deps:** update ghcr.io/open-feature/flagd docker tag to v0.17.1 ([#255](https://github.com/open-feature/ruby-sdk-contrib/issues/255)) ([dc8dc9b](https://github.com/open-feature/ruby-sdk-contrib/commit/dc8dc9b954f61fc1c14fb69db33724b7ddb99abf))
* **deps:** update ghcr.io/open-feature/flagd docker tag to v0.18.0 ([#257](https://github.com/open-feature/ruby-sdk-contrib/issues/257)) ([19cc45a](https://github.com/open-feature/ruby-sdk-contrib/commit/19cc45aba35ca7a8f5a8cdf0140b9e886961b21e))
* **deps:** update ghcr.io/open-feature/flagd docker tag to v0.18.1 ([#279](https://github.com/open-feature/ruby-sdk-contrib/issues/279)) ([cf58cdb](https://github.com/open-feature/ruby-sdk-contrib/commit/cf58cdb40f033ab62c8c866b4cbb05f2605d8507))
* **deps:** update ghcr.io/open-feature/flagd docker tag to v0.18.2 ([#281](https://github.com/open-feature/ruby-sdk-contrib/issues/281)) ([47d39d3](https://github.com/open-feature/ruby-sdk-contrib/commit/47d39d330590d435fa3fbf5a735b857ae9ceff10))
* **deps:** update providers/openfeature-flagd-provider/schemas digest to 3aecf63 ([#222](https://github.com/open-feature/ruby-sdk-contrib/issues/222)) ([80b7f16](https://github.com/open-feature/ruby-sdk-contrib/commit/80b7f16184f6c646568f043e50028cbeb473107c))
* **deps:** update providers/openfeature-flagd-provider/test-harness digest to 05e34e7 ([#230](https://github.com/open-feature/ruby-sdk-contrib/issues/230)) ([9c4d1e7](https://github.com/open-feature/ruby-sdk-contrib/commit/9c4d1e7e345d709149a42f44fa374959b199e6f3))
* **deps:** update providers/openfeature-flagd-provider/test-harness digest to 5022ee2 ([#228](https://github.com/open-feature/ruby-sdk-contrib/issues/228)) ([c856315](https://github.com/open-feature/ruby-sdk-contrib/commit/c8563159a140344c8a3a392a95431cb0c7f7bc9b))
* **deps:** update providers/openfeature-flagd-provider/test-harness digest to b308c1b ([#223](https://github.com/open-feature/ruby-sdk-contrib/issues/223)) ([bab0033](https://github.com/open-feature/ruby-sdk-contrib/commit/bab0033f9782ea425788034ea234e9a2b569e260))
* **flagd:** fix lint and fractional expectations for flagd v0.18.0 ([#262](https://github.com/open-feature/ruby-sdk-contrib/issues/262)) ([56a6500](https://github.com/open-feature/ruby-sdk-contrib/commit/56a650012e7b9f17cae35b096043c8159577ed9f))
* require Ruby &gt;= 3.4 and test only on 3.4 and 4.0 ([#264](https://github.com/open-feature/ruby-sdk-contrib/issues/264)) ([89489ce](https://github.com/open-feature/ruby-sdk-contrib/commit/89489ceb37f3d9dbebc29982a265bb7aeecc6af7))
* resolve open dependabot security alerts ([#180](https://github.com/open-feature/ruby-sdk-contrib/issues/180)) ([b96958f](https://github.com/open-feature/ruby-sdk-contrib/commit/b96958ffd4603caf8b64dcf432a729a44289afc0))
* resolve open dependabot security alerts ([#203](https://github.com/open-feature/ruby-sdk-contrib/issues/203)) ([a1ab3a3](https://github.com/open-feature/ruby-sdk-contrib/commit/a1ab3a38f8221ea822792f098c5213a071c01d68))
* use testcontainers for e2e tests ([#213](https://github.com/open-feature/ruby-sdk-contrib/issues/213)) ([1101d49](https://github.com/open-feature/ruby-sdk-contrib/commit/1101d4990d64c4905404a98aab8d3c3b602bf2d1))


### 🚀 Performance

* freeze provider metadata so hooks skip the per-evaluation copy ([#274](https://github.com/open-feature/ruby-sdk-contrib/issues/274)) ([7a13862](https://github.com/open-feature/ruby-sdk-contrib/commit/7a138628c2b09e32631786669cfa3255b0ec4c40))


### 🛠️ Build

* **deps-dev:** bump json from 2.19.0 to 2.19.2 in /providers/openfeature-flagd-provider ([#139](https://github.com/open-feature/ruby-sdk-contrib/issues/139)) ([fdab199](https://github.com/open-feature/ruby-sdk-contrib/commit/fdab199870ffa27e96002e9c3239057223af2944))
* **flagd:** generate grpc bindings at build time ([#215](https://github.com/open-feature/ruby-sdk-contrib/issues/215)) ([afd0d8c](https://github.com/open-feature/ruby-sdk-contrib/commit/afd0d8c35ad374d161cd9d342c8c156f7a033a37))

## [0.1.7](https://github.com/open-feature/ruby-sdk-contrib/compare/openfeature-flagd-provider/v0.1.6...openfeature-flagd-provider/v0.1.7) (2026-03-18)


### 🧹 Chore

* **deps:** update dependency ruby to v3.4.9 ([#107](https://github.com/open-feature/ruby-sdk-contrib/issues/107)) ([e0d4314](https://github.com/open-feature/ruby-sdk-contrib/commit/e0d4314f1183cc80e84ba04980fe2d01584bec9c))

## [0.1.6](https://github.com/open-feature/ruby-sdk-contrib/compare/openfeature-flagd-provider/v0.1.5...openfeature-flagd-provider/v0.1.6) (2026-03-09)


### 🐛 Bug Fixes

* **flagd:** delegate method() through ConfiguredClient for conformance ([51fcb5b](https://github.com/open-feature/ruby-sdk-contrib/commit/51fcb5bd4e22d249cd18ef6bd13b37572e6c1d94))

## [0.1.5](https://github.com/open-feature/ruby-sdk-contrib/compare/openfeature-flagd-provider/v0.1.4...openfeature-flagd-provider/v0.1.5) (2026-03-09)


### ✨ New Features

* add OFREP provider ([#80](https://github.com/open-feature/ruby-sdk-contrib/issues/80)) ([e33e0ab](https://github.com/open-feature/ruby-sdk-contrib/commit/e33e0ab340193eee4434df65bb33e1002a69eaad))


### 🧹 Chore

* add conformance tests, SimpleCov, version standardization, and README improvements ([#95](https://github.com/open-feature/ruby-sdk-contrib/issues/95)) ([1c430a9](https://github.com/open-feature/ruby-sdk-contrib/commit/1c430a92041a7841ac01a2642a66376b8259acd2))
* improve repository maturity and contributor experience ([#91](https://github.com/open-feature/ruby-sdk-contrib/issues/91)) ([7e28025](https://github.com/open-feature/ruby-sdk-contrib/commit/7e280257e6f543bc46537f43aeac302be003b47b))

## [0.1.4](https://github.com/open-feature/ruby-sdk-contrib/compare/openfeature-flagd-provider/v0.1.3...openfeature-flagd-provider/v0.1.4) (2026-03-08)


### 🧹 Chore

* update minimum Ruby version to &gt;= 3.4 ([#83](https://github.com/open-feature/ruby-sdk-contrib/issues/83)) ([ccf689a](https://github.com/open-feature/ruby-sdk-contrib/commit/ccf689a097de8d7db86fffd84b2127ac75687d4c))

## [0.1.3](https://github.com/open-feature/ruby-sdk-contrib/compare/openfeature-flagd-provider/v0.1.2...openfeature-flagd-provider/v0.1.3) (2026-03-07)


### ✨ New Features

* **flagd:** support kwargs configuration and add lazy root_cert reader ([#78](https://github.com/open-feature/ruby-sdk-contrib/issues/78)) ([981f6fc](https://github.com/open-feature/ruby-sdk-contrib/commit/981f6fc95160cda80df87e062f5bfbbb73e770b5))

## [0.1.2](https://github.com/open-feature/ruby-sdk-contrib/compare/openfeature-flagd-provider/v0.1.1...openfeature-flagd-provider/v0.1.2) (2024-08-29)


### 🐛 Bug Fixes

* Fractional evaluation ([#41](https://github.com/open-feature/ruby-sdk-contrib/issues/41)) ([5bb34f2](https://github.com/open-feature/ruby-sdk-contrib/commit/5bb34f2f1cd880e0bc77597594cb33a2dba092e6))

## [0.1.1](https://github.com/open-feature/ruby-sdk-contrib/compare/openfeature-flagd-provider/v0.1.0...openfeature-flagd-provider/v0.1.1) (2024-07-11)


### ✨ New Features

* Use integer and float specific resolver methods ([#26](https://github.com/open-feature/ruby-sdk-contrib/issues/26)) ([6baa243](https://github.com/open-feature/ruby-sdk-contrib/commit/6baa243f7586d65796fdba9a567352c66d100fde))


### 🧹 Chore

* **flagd:** update spec metadata links ([#36](https://github.com/open-feature/ruby-sdk-contrib/issues/36)) ([400d625](https://github.com/open-feature/ruby-sdk-contrib/commit/400d6254c164b8c3623bf2b18c5bea66580b0b1a))

## [0.1.0](https://github.com/open-feature/ruby-sdk-contrib/compare/openfeature-flagd-provider-v0.0.1...openfeature-flagd-provider/v0.1.0) (2024-05-16)


### ⚠ BREAKING CHANGES

* update flagd name and grpc schema ([#30](https://github.com/open-feature/ruby-sdk-contrib/issues/30))

### ✨ New Features

* Add flagd provider ([#2](https://github.com/open-feature/ruby-sdk-contrib/issues/2)) ([98b695b](https://github.com/open-feature/ruby-sdk-contrib/commit/98b695b05eb1525cb796479be8b36c2751297b98))
* Add support for unix socket path and secure connection ([#8](https://github.com/open-feature/ruby-sdk-contrib/issues/8)) ([88436c7](https://github.com/open-feature/ruby-sdk-contrib/commit/88436c7175373552bc7cad236297028bb655e12d))
* Flagd provider uses structs from sdk ([#24](https://github.com/open-feature/ruby-sdk-contrib/issues/24)) ([d437e7f](https://github.com/open-feature/ruby-sdk-contrib/commit/d437e7f72f3790d6c82ce1d006efdd528da7402e))
* integrate flagd provider with OpenFeature SDK ([#18](https://github.com/open-feature/ruby-sdk-contrib/issues/18)) ([80d6d02](https://github.com/open-feature/ruby-sdk-contrib/commit/80d6d028fbe762fae243d687bba7f9642bb2c116))
* Return default value on error ([#25](https://github.com/open-feature/ruby-sdk-contrib/issues/25)) ([f365c6d](https://github.com/open-feature/ruby-sdk-contrib/commit/f365c6db6ab8465c39d55764c7715f81d6d7f922))
* update flagd name and grpc schema ([#30](https://github.com/open-feature/ruby-sdk-contrib/issues/30)) ([ddd438a](https://github.com/open-feature/ruby-sdk-contrib/commit/ddd438abc3c7b6d586c36ea94060c75448e99f27))


### 🧹 Chore

* Format with standard ([#20](https://github.com/open-feature/ruby-sdk-contrib/issues/20)) ([bf25043](https://github.com/open-feature/ruby-sdk-contrib/commit/bf25043f87bdd9cd2bc8527fead8f4a0c3b95eff))
* Make things work ([#13](https://github.com/open-feature/ruby-sdk-contrib/issues/13)) ([5968037](https://github.com/open-feature/ruby-sdk-contrib/commit/5968037b7290f7f84ca96e621bf136f7c7a42e8a))
* update link to use new doc domain ([#12](https://github.com/open-feature/ruby-sdk-contrib/issues/12)) ([9baff65](https://github.com/open-feature/ruby-sdk-contrib/commit/9baff65051522705606e336ba1fe614115907418))
* upgrade grpc client ([#16](https://github.com/open-feature/ruby-sdk-contrib/issues/16)) ([23ed78a](https://github.com/open-feature/ruby-sdk-contrib/commit/23ed78a830c81030e1fb40d0aef04ea5458d2d6d))


### 🔄 Refactoring

* OpenFeature::FlagD::Provider::Configuration ([#14](https://github.com/open-feature/ruby-sdk-contrib/issues/14)) ([3686eb5](https://github.com/open-feature/ruby-sdk-contrib/commit/3686eb5c31ec0e6af97bc74ff58ffb815b78e114))
