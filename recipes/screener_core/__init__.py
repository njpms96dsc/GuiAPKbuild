import os
import shutil
from pythonforandroid.recipe import CythonRecipe
from pythonforandroid.util import current_directory


class ScreenerCoreRecipe(CythonRecipe):
    version = "0.2"
    url = None
    name = "screener_core"
    depends = ["python3", "kivy", "kivymd", "requests"]

    def should_build(self, arch):
        return True

    def build_arch(self, arch):
        build_dir = self.get_build_dir(arch.arch)
        os.makedirs(build_dir, exist_ok=True)

        # Locate repo root (works in Buildozer / GitHub Actions)
        repo_dir = os.environ.get("GITHUB_WORKSPACE") or os.getcwd()
        for fname in ("screener_core.pyx", "setup.py"):
            src_path = os.path.join(repo_dir, fname)
            if os.path.exists(src_path):
                shutil.copy2(src_path, os.path.join(build_dir, fname))

        with current_directory(build_dir):
            self.build_cython_components(arch)
            self.install_python_package(arch)


recipe = ScreenerCoreRecipe()
