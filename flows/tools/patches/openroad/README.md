[install-openroad.sh](../../install-openroad.sh) applies these patches to [OpenROAD at commit 5fdd318](https://github.com/The-OpenROAD-Project/OpenROAD/commit/5fdd3182fe927db38d80aaf82111b47540d912a9). See [LICENSE.OpenROAD](LICENSE.OpenROAD) for OpenROAD's BSD 3-Clause license.

Patch 0009 adds `write_aig.cc` under Apache-2.0. Patch 0012 adapts code from Yosys's `maccmap.cc` and `booth.cc` and includes their [ISC notices](LICENSE.Yosys). Patch 0015 also modifies sv-elab, whose ISC license is in [LICENSE.sv-elab](LICENSE.sv-elab).
