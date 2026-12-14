package;

#if cpp
typedef Window = backend.native.Window;
#elseif js
typedef Window = backend.web.Window;
#else
#error "Window supports only C++ and JavaScript targets."
#end
