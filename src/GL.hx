package;

#if cpp
typedef GL = backend.native.GL;
#elseif js
typedef GL = backend.web.GL;
#else
#error "GL supports only C++ and JavaScript targets."
#end
