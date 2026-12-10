package ds;

/**
 * Slot storage with recycled slots and generation-based integer handles.
 * Old handles remain invalid after their slot is reused.
 */
class GenerationalSlotArray<T> {
    private var _slots:Array<T>;
    private var _generations:Array<Int>;
    private var _freeSlots:Array<Int>;
    private var _count:Int = 0;

    public var count(get, never):Int;
    private inline function get_count():Int return _count;

    public function new(initialCapacity:Int = 8) {
        _slots = [];
        _generations = [];
        _freeSlots = [];
        reserve(initialCapacity);
    }

    public function reserve(minimumCapacity:Int):Void {
        if (minimumCapacity <= _slots.length) return;
        var oldLength = _slots.length;
        _slots.resize(minimumCapacity);
        _generations.resize(minimumCapacity);
        for (i in oldLength...minimumCapacity) {
            _slots[i] = cast null;
            _generations[i] = 0;
            _freeSlots.push(i);
        }
    }

    public function add(item:T):Int {
        if (item == null) return -1;

        var slot:Int;
        if (_freeSlots.length > 0) {
            slot = _freeSlots.pop();
        } else {
            slot = _slots.length;
            if (slot >= 65536) throw "GenerationalSlotArray handle capacity exceeded";
            reserve(slot + 1);
            slot = _freeSlots.pop();
        }

        _slots[slot] = item;
        _count++;
        return makeHandle(slot, _generations[slot]);
    }

    public function remove(handle:Int):Void {
        var slot = getSlot(handle);
        if (!isValid(handle)) return;
        _slots[slot] = cast null;
        _generations[slot] = (_generations[slot] + 1) % 32768;
        _freeSlots.push(slot);
        _count--;
    }

    public inline function get(handle:Int):T {
        var slot = getSlot(handle);
        if (!isValid(handle)) return cast null;
        return _slots[slot];
    }

    public function isValid(handle:Int):Bool {
        var slot = getSlot(handle);
        if (slot < 0 || slot >= _slots.length) return false;
        return _slots[slot] != null
            && getGeneration(handle) == _generations[slot];
    }

    public function indexOf(item:T):Int {
        for (slot in 0..._slots.length) {
            if (_slots[slot] == item) return makeHandle(slot, _generations[slot]);
        }
        return -1;
    }

    public function clear():Void {
        _count = 0;
        _freeSlots = [];
        for (slot in 0..._slots.length) {
            _slots[slot] = cast null;
            _generations[slot] = (_generations[slot] + 1) % 32768;
            _freeSlots.push(slot);
        }
    }

    public function iterator():Iterator<T> {
        var slot = 0;
        var slots = _slots;
        return {
            hasNext: function() {
                while (slot < slots.length && slots[slot] == null) slot++;
                return slot < slots.length;
            },
            next: function() {
                var value = slots[slot];
                slot++;
                return value;
            }
        };
    }

    private inline function makeHandle(slot:Int, generation:Int):Int {
        return generation * 65536 + slot;
    }

    private inline function getSlot(handle:Int):Int {
        var generation = getGeneration(handle);
        return handle - generation * 65536;
    }

    private inline function getGeneration(handle:Int):Int {
        return Std.int(handle / 65536);
    }
}
