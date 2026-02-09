Running tests:

```
# make sure we use oss-cad-suite's version of python / pip
source ../../videomancer-sdk/build/oss-cad-suite/enviroment

# vunit-hdl has a dependency on setuptools-scm<3
# it uses the deprecated "pkg_resources",
# which was removed entirely in setuptools>=81
pip3 install -U "setuptools<81"

# requires --no-build-isolation to deal with the old setuptools
# see https://github.com/VUnit/vunit/issues/1158
pip3 install vunit-hdl --no-build-isolation

# now we can run tests and output simulation waveforms!
python3 test.py --gui
```