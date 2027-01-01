from setuptools import setup, find_packages

setup(
    name="vendo-ai",
    version="1.0.0",
    packages=find_packages(exclude=["tests*", "apps/web*"]),
)
