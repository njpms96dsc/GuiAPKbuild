import os
import shutil
from pythonforandroid.recipe import CythonRecipe


class ScreenerCoreRecipe(CythonRecipe):
    version = "0.2"
    url = None
    name = "screener_core"
    depends = ["python3", "kivy", "kivymd", "requests"]
    site_packages_name = "screener_core"

    def get_recipe_env(self, arch, with_flags_in_cc=True):
        env = super().get_recipe_env(arch, with_flags_in_cc=with_flags_in_cc)
        return env

    def build_arch(self, arch):
        build_dir = self.get_build_dir(arch.arch)
        os.makedirs(build_dir, exist_ok=True)

        src_root = self.ctx.setup_dir
        for fname in ("screener_core.pyx", "setup.py"):
            src_path = os.path.join(src_root, fname)
            if os.path.exists(src_path):
                shutil.copy2(src_path, os.path.join(build_dir, fname))

        super().build_arch(arch)


recipe = ScreenerCoreRecipe()
