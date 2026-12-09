import os
from setuptools import Extension, setup

try:
    from Cython.Build import cythonize
    USE_CYTHON = True
except ImportError:
    USE_CYTHON = False

ext_source = "screener_core.pyx" if USE_CYTHON else "screener_core.c"

extensions = [
    Extension(
        name="screener_core",
        sources=[ext_source],
    )
]

if USE_CYTHON and os.path.exists("screener_core.pyx"):
    extensions = cythonize(
        extensions,
        compiler_directives={"language_level": "3"},
    )

setup(
    name="screener_core",
    version="0.2",
    description="Compiled Cython core for NSE Pro Screener",
    ext_modules=extensions,
)
