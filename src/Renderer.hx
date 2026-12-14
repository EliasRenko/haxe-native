package;

#if cpp
typedef Renderer = backend.native.Renderer;
#elseif js
typedef Renderer = backend.web.Renderer;
#else
#error "Renderer supports only C++ and JavaScript targets."
#end
