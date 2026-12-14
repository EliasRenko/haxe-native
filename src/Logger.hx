package;

#if cpp
typedef Logger = backend.native.Logger;
#elseif js
typedef Logger = backend.web.Logger;
#else
#error "Logger supports only C++ and JavaScript targets."
#end
