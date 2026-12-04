import os

import only_in_venv


def greet(name: str) -> str:
    return "hello " + name


count: int = greet("world")
print(only_in_venv.VALUE)
