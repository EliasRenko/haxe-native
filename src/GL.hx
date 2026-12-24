package;

#if cpp
typedef GL = backend.native.GL;
#else
#error "GL supports only the C++ target."
#end
