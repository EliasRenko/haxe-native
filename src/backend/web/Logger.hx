package backend.web;

import js.Browser;
import types.LogPriority;
import types.LogCategory;

class Logger {
    public static var active:Bool = true;
    public static var onMessage:Null<String -> Void>;
    public static var logHistory(get, null):String;

    private static var __logHistory:String = "";
    private static var __priorities:Map<Int, Int> = new Map();

    public static function initialize(?debugMode:Bool = false):Void {
        if (!debugMode) return;
        enablePriorityForCategory(LogCategory.APP, LogPriority.DEBUG);
        enablePriorityForCategory(LogCategory.ASSERT, LogPriority.DEBUG);
        enablePriorityForCategory(LogCategory.SYSTEM, LogPriority.DEBUG);
        enablePriorityForCategory(LogCategory.AUDIO, LogPriority.DEBUG);
        enablePriorityForCategory(LogCategory.VIDEO, LogPriority.DEBUG);
        enablePriorityForCategory(LogCategory.RENDERER, LogPriority.DEBUG);
        enablePriorityForCategory(LogCategory.INPUT, LogPriority.DEBUG);
        enablePriorityForCategory(LogCategory.TEST, LogPriority.DEBUG);
        enablePriorityForCategory(LogCategory.RUNTIME, LogPriority.DEBUG);
        enablePriorityForCategory(LogCategory.RESOURCES, LogPriority.DEBUG);
        enablePriorityForCategory(LogCategory.STATE, LogPriority.DEBUG);
    }

    public static function release():Void {
        resetLogPriorities();
        onMessage = null;
    }

    public static function clearHistory():Void {
        __logHistory = "";
    }

    public static function enablePriorityForCategory(category:Int, priority:Int):Void {
        __priorities.set(category, priority);
    }

    public static function disablePriorityForCategory(category:Int):Void {
        __priorities.set(category, LogPriority.INVALID);
    }

    public static function getLogPriority(category:Int):Int {
        return __priorities.exists(category) ? __priorities.get(category) : LogPriority.INFO;
    }

    public static function resetLogPriorities():Void {
        __priorities.clear();
    }

    public static function logTrace(category:Int, message:String):Void {
        output(LogPriority.TRACE, category, message);
        append("TRACE", category, message);
    }

    public static function logVerbose(category:Int, message:String):Void {
        output(LogPriority.VERBOSE, category, message);
        append("VERBOSE", category, message);
    }

    public static function logDebug(category:Int, message:String):Void {
        output(LogPriority.DEBUG, category, message);
        append("DEBUG", category, message);
    }

    public static function logInfo(category:Int, message:String):Void {
        output(LogPriority.INFO, category, message);
        append("INFO", category, message);
    }

    public static function logWarn(category:Int, message:String):Void {
        output(LogPriority.WARN, category, message);
        append("WARN", category, message);
    }

    public static function logError(category:Int, message:String):Void {
        output(LogPriority.ERROR, category, message);
        append("ERROR", category, message);
    }

    public static function logCritical(category:Int, message:String):Void {
        output(LogPriority.CRITICAL, category, message);
        append("CRITICAL", category, message);
    }

    private static function output(priority:Int, category:Int, message:String):Void {
        var minimum = getLogPriority(category);
        if (minimum == -1 || priority < minimum) return;
        var line = "[" + getCategoryName(category) + "] " + message;
        if (priority >= 5) Browser.console.error(line);
        else if (priority == 4) Browser.console.warn(line);
        else Browser.console.log(line);
    }

    private static function append(priority:String, category:Int, message:String):Void {
        if (!active) return;
        var line = "[" + priority + "] [" + getCategoryName(category) + "] " + message;
        __logHistory += line + "\n";
        if (onMessage != null) onMessage(line);
    }

    private static function getCategoryName(category:Int):String {
        switch (category) {
            case LogCategory.APP: return "App";
            case LogCategory.ASSERT: return "Assert";
            case LogCategory.SYSTEM: return "System";
            case LogCategory.AUDIO: return "Audio";
            case LogCategory.VIDEO: return "Video";
            case LogCategory.RENDERER: return "Renderer";
            case LogCategory.INPUT: return "Input";
            case LogCategory.TEST: return "Test";
            case LogCategory.RUNTIME: return "Runtime";
            case LogCategory.RESOURCES: return "Resources";
            case LogCategory.STATE: return "State";
            default: return "Unknown";
        }
    }

    private static function get_logHistory():String {
        return __logHistory;
    }
}
