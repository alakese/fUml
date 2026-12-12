TEMPLATE = subdirs
SUBDIRS = \
    syntaxchecker \
    src \
    tests

syntaxchecker.file = lib/SyntaxChecker.pro
src.depends = syntaxchecker
tests.depends = syntaxchecker
