#-------------------------------------------------
#
# Project created by QtCreator 2014-08-16T17:29:54
#
#-------------------------------------------------

QT       -= gui

TARGET = SyntaxChecker
TEMPLATE = lib

DEFINES += SYNTAXCHECKER_LIBRARY

SOURCES += syntaxchecker.cpp

# syntaxchecker_global.h only exists in src/includes
INCLUDEPATH += $$PWD/../src/includes
HEADERS += syntaxchecker.h\
        $$PWD/../src/includes/syntaxchecker_global.h

# Put the library where src.pro and the tests link against it
DESTDIR = $$PWD/../src/libs

unix {
    target.path = /usr/lib
    INSTALLS += target
}
