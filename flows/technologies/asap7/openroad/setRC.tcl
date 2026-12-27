# SPDX-License-Identifier: BSD-3-Clause
# Source: https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts/blob/09df6d28c6af8aa479bf4784930484a1b5fb4196/flow/platforms/asap7/setRC.tcl
# Copyright (c) 2018-2023, The Regents of the University of California
# All rights reserved.
#
# Redistribution and use in source and binary forms, with or without
# modification, are permitted provided that the following conditions are met:
#
# * Redistributions of source code must retain the above copyright notice, this
#   list of conditions and the following disclaimer.
#
# * Redistributions in binary form must reproduce the above copyright notice,
#   this list of conditions and the following disclaimer in the documentation
#   and/or other materials provided with the distribution.
#
# * Neither the name of the copyright holder nor the names of its
#   contributors may be used to endorse or promote products derived from
#   this software without specific prior written permission.
#
# THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
# AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
# IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
# DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE
# FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
# DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR
# SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
# CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
# OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
# OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

set_layer_rc -layer M1 -resistance 7.04175E-02 -capacitance 1e-10
set_layer_rc -layer M2 -resistance 2.97127E-02 -capacitance 1.74942E-01
set_layer_rc -layer M3 -resistance 3.12870E-02 -capacitance 1.55554E-01
set_layer_rc -layer M4 -resistance 1.80365E-02 -capacitance 1.78475E-01
set_layer_rc -layer M5 -resistance 1.89935E-02 -capacitance 1.64264E-01
set_layer_rc -layer M6 -resistance 1.18796E-02 -capacitance 1.87426E-01
set_layer_rc -layer M7 -resistance 1.25096E-02 -capacitance 1.62979E-01
set_layer_rc -layer M8 -resistance 8.44765E-03 -capacitance 1.03962E-01
set_layer_rc -layer M9 -resistance 8.89556E-03 -capacitance 9.28446E-02

set_wire_rc -signal -resistance 2.65684E-02 -capacitance 1.65790E-01
set_wire_rc -clock -resistance 2.14161E-02 -capacitance 1.45426E-01

set_layer_rc -via V1 -resistance 1.72E-02
set_layer_rc -via V2 -resistance 1.72E-02
set_layer_rc -via V3 -resistance 1.72E-02
set_layer_rc -via V4 -resistance 1.18E-02
set_layer_rc -via V5 -resistance 1.18E-02
set_layer_rc -via V6 -resistance 8.20E-03
set_layer_rc -via V7 -resistance 8.20E-03
set_layer_rc -via V8 -resistance 6.30E-03
set_layer_rc -via V9 -resistance 6.30E-03
