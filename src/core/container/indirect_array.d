module dulse.core.container.indirect_array;

import std.algorithm : all, map, SwapStrategy;
import algo = std.algorithm : remove, sort, uniq;
import std.array : Appender, array;
import std.range : iota;
import core.internal.hash;

struct IndirectArray(Type) if (!is(Type == Index))
{
	IndexList index_list;
	DataStorage!Type data_list;

	this(const IndexList index_list, const(Type)[] data_list) pure nothrow @safe
	{
		this.index_list = IndexList(index_list.list);
		this.data_list = DataStorage!Type(data_list);
		return;
	}

	this(const(Index)[] index_list, const(Type)[] data_list) pure nothrow @safe
	{
		this.index_list = IndexList(index_list);
		this.data_list = DataStorage!Type(data_list);
		return;
	}

	this(size_t[] index_list, Type[] data_list) pure nothrow @safe
	{
		this.index_list = IndexList(index_list);
		this.data_list = DataStorage!Type(data_list);
		return;
	}

	typeof(this) dup() const scope pure nothrow @safe
	{
		IndirectArray!Type ret;
		ret.index_list = this.index_list.dup;
		ret.data_list = this.data_list.dup;
		return ret;
	}

	invariant
	{
		assert(this.is_valid);
	}
	// self
	ref inout(IndexList) indices() inout pure nothrow @nogc @safe
	{
		return this.index_list;
	}

	ref inout(DataStorage!Type) data() inout pure nothrow @nogc @safe
	{
		return this.data_list;
	}
	// property
	@property bool is_empty() const pure nothrow @nogc @safe
	{
		return this.indices.is_empty;
	}

	@property size_t count() const scope pure nothrow @nogc @safe
	{
		return this.indices.count;
	}

	@property size_t count_data() const scope pure nothrow @nogc @safe
	{
		return this.data.count;
	}

	private @property bool is_valid() const scope pure nothrow @nogc @safe
	{
		foreach (_index; this.index_list.list)
		{
			if (!this.data_list.valid_index(_index))
			{
				return false;
			}
		}
		return true;
	}

	size_t toHash() const scope pure nothrow @safe
	{
		size_t ret = hashOf(this.count);
		foreach (count; 0 .. this.count)
		{
			ret = hashOf(this.index(count), ret);
		}
		return ret;
	}
	// refer
	Type opIndex(in size_t l_index) const pure nothrow @nogc @safe
	{
		return this.index(l_index);
	}

	Type index(in size_t rel_index) const pure nothrow @nogc @safe
	in (rel_index < index_list.count)
	{
		if (!this.data.valid_index(index_of(rel_index)))
		{
			return Type.init;
		}
		return this.data_list[index_list[rel_index].index];
	}

	Type opIndex(in Index index) const scope pure nothrow @nogc @safe
	{
		return this.index(index);
	}

	Type index(in Index index) const scope pure nothrow @nogc @safe
	{
		return this.data_list[index._physical_index];
	}

	Type[] opSlice() const pure nothrow @safe
	{
		return this.slice(0, this.count);
	}

	Type[] opSlice(in size_t i_1, in size_t i_2) const scope pure nothrow @safe
	{
		return this.slice(i_1, i_2);
	}

	Type[] slice(in size_t i_1, in size_t i_2) const scope pure nothrow @safe
	in (i_1 <= i_2)
	in (i_2 <= this.index_list._list.length)
	{
		Appender!(Type[]) ret;
		ret.reserve(i_2 - i_1);
		foreach (count; i_1 .. i_2)
		{
			if (!this.data.valid_index(index_of(count)))
			{
				continue;
			}
			ret ~= this.index(count);
		}
		return ret[];
	}

	bool opEquals(in IndirectArray!Type other) const pure nothrow @nogc @safe
	{
		return equal(this, other);
	}

	bool opEquals(in Type[] other) const pure nothrow @nogc @safe
	{
		return equal(this, other);
	}

	ref inout(Index) index_of(in size_t rel_index) inout pure nothrow @nogc @safe
	{
		return this.index_list.list[rel_index];
	}

	size_t opDollar() const pure nothrow @nogc @safe
	{
		return this.index_list.count;
	}

	int opApply(scope int delegate(ref Type) @safe dg) @safe
	{
		foreach (ref Index _index; this.index_list.list)
		{
			scope int result;
			if (!this.data.valid_index(_index))
			{
				continue;
			}
			result = dg(this.data_list[_index.index]);
			if (result)
			{
				return result;
			}
		}
		return 0;
	}
	// mutation
	// 
	Index opIndexAssign(Index value, in size_t index) pure nothrow @nogc @safe
	{
		this.index_list[index] = value;
		return value;
	}

	Type opIndexAssign(Type value, in size_t index)
	{
		this.data_list[this.index_list[index].index] = value;
		return value;
	}

	ref typeof(this) clear() pure nothrow @safe
	{
		this.index_list.clear();
		return this;
	}

	typeof(this) opBinary(string op : "~")(const IndirectArray rhs) const pure nothrow @safe
	{
		return concat(this, rhs);
	}

	typeof(this) opBinary(string op : "~")(in Index[] indices...) const pure nothrow @safe
	{
		return concat(this, indices);
	}

	ref typeof(this) opOpAssign(string op : "~")(in IndirectArray rhs) pure nothrow @safe
	{
		this = concat(this, rhs);
		return this;
	}

	ref typeof(this) opOpAssign(string op : "~")(in Index[] rhs) pure nothrow @safe
	{
		this = concat(this, rhs);
		return this;
	}

	ref typeof(this) remove(size_t[] rm_list...) pure nothrow @safe
	{
		this.index_list.remove(rm_list);
		return this;
	}

	ref typeof(this) swap(in size_t i_1, in size_t i_2)
	{
		this.index_list.swap(i_1, i_2);
		return this;
	}

	IndirectArray!Type sorted() const pure nothrow @safe
	{
		IndirectArray!Type ret = this.dup;
		ret.indices.sort;
		return ret;
	}

	ref typeof(this) sort() pure nothrow @nogc @safe
	{
		this.index_list.sort();
		return this;
	}
}

bool equal(T)(in IndirectArray!T lhs, in IndirectArray!T rhs) pure nothrow @nogc @safe
{
	if (lhs.count != rhs.count)
	{
		return false;
	}
	return iota(lhs.count)
		.all!((size_t i) @safe { return lhs.index(i) == rhs.index(i); });
}

bool equal(Type)(in IndirectArray!Type lhs, in Type[] rhs) pure nothrow @nogc @safe
{
	if (lhs.index_list.count != rhs.length)
	{
		return false;
	}
	return iota(lhs.index_list.count)
		.all!((i) @safe { return lhs.index(i) == rhs[i]; });
}

IndirectArray!T concat(T)(const IndirectArray!T lhs, const IndirectArray!T rhs) pure nothrow @safe
{
	IndirectArray!T ret;

	ret.index_list = IndexList(lhs.indices.list ~ rhs.indices.list.dup
			.map!(
				(i) @safe { i._physical_index += lhs.count_data; return i; })
			.array);
	ret.data_list = concat(lhs.data_list, rhs.data_list);
	return ret;
}

IndirectArray!T concat(T)(in IndirectArray!T lhs, in Index[] rhs) pure nothrow @safe
{
	return IndirectArray!T(
		lhs.indices.list ~ IndexList(rhs),
		lhs.data,
	);
}

struct IndexList
{
	Index[] _list;

	this(const(Index)[] index_list...) pure nothrow @safe
	{
		this._list = index_list.dup;
		return;
	}

	this(const(size_t)[] index_list...) pure nothrow @safe
	{
		this._list = index_list.map!(index => Index(index)).array();
		return;
	}

	IndexList dup() const scope pure nothrow @safe
	{
		IndexList ret;
		ret._list = this._list.dup;
		return ret;
	}
	// self
	@property ref inout(Index[]) list() inout scope return pure nothrow @nogc @safe
	{
		return this._list;
	}
	// property
	@property size_t count() const scope pure nothrow @nogc @safe
	{
		return this._list.length;
	}

	size_t opDollar() const pure nothrow @nogc @safe
	{
		return this._list.length;
	}

	@property bool is_empty() const pure nothrow @nogc @safe
	{
		return this._list.length == 0;
	}

	size_t toHash() const pure nothrow @safe
	{
		return hashOf(this._list);
	}

	// refer 
	inout(Index) opIndex(in size_t index) inout scope pure nothrow @nogc @safe
	{
		return this._list[index];
	}

	inout(Index) index(in size_t index) inout scope pure nothrow @nogc @safe
	{
		return this._list[index];
	}

	inout(Index[]) opSlice() inout pure nothrow @nogc @safe
	{
		return this._list[0 .. $];
	}

	inout(Index[]) opSlice(in size_t i_1, in size_t i_2) inout pure nothrow @nogc @safe
	{
		return this._list[i_1 .. i_2];
	}

	bool opEquals(in IndexList other) const pure nothrow @nogc @safe
	{
		return equal(this, other);
	}

	int opApply(scope int delegate(const Index) pure nothrow @nogc @safe dg) const scope pure nothrow @nogc @safe
	{
		int result = 0;

		foreach (_i; 0 .. this.count)
		{
			result = dg(this._list[_i]);
			if (result)
				break;
		}

		return result;
	}

	// mutation
	Index opIndexAssign(Index value, in size_t index) pure nothrow @nogc @safe
	{
		this._list[index] = value;
		return value;
	}

	ref typeof(this) clear() return pure nothrow @nogc @safe
	{
		this._list = [];
		return this;
	}

	typeof(this) opBinary(string op : "~")(IndexList rhs) const pure nothrow @safe
	{
		return concat(this, rhs);
	}

	ref typeof(this) opOpAssign(string op : "~")(IndexList rhs) pure nothrow @safe
	{
		this = concat(this, rhs);
		return this;
	}

	typeof(this) opBinary(string op : "~")(const(Index)[] rhs...) const pure nothrow @safe
	{
		return concat(this, rhs);
	}

	ref typeof(this) opOpAssign(string op : "~")(const(Index)[] rhs...) pure nothrow @safe
	{
		this = concat(this, rhs);
		return this;
	}

	typeof(this) remove(size_t[] indices...) pure nothrow @nogc @safe
	in (indices.all!(i => i < this._list.length))
	{
		foreach_reverse (_index; indices.sort.uniq)
		{
			foreach (_i_2; _index .. this._list.length - 1u)
			{
				this._list[_i_2] = this._list[_i_2 + 1u];
			}
			this._list = this._list[0 .. $ - 1];
		}
		return this;
	}

	ref typeof(this) swap(in size_t i_1, in size_t i_2) return pure nothrow @nogc @safe
	in (i_1 < this._list.length)
	in (i_2 < this._list.length)
	{
		scope Index buf;
		buf = this._list[i_1];
		this._list[i_1] = this._list[i_2];
		this._list[i_2] = buf;
		return this;
	}

	typeof(this) sorted() const return pure nothrow @safe
	{
		IndexList ret = this.dup;
		ret._list.sort();
		return ret;
	}

	ref typeof(this) sort() return pure nothrow @nogc @safe
	{
		this._list.sort();
		return this;
	}
}

bool equal(in IndexList lhs, in IndexList rhs) pure nothrow @nogc @safe
{
	if (lhs.count != rhs.count)
	{
		return false;
	}
	return iota(lhs.count)
		.all!(count => lhs.list[count] == rhs.list[count]);
}

IndexList concat(in IndexList lhs, in IndexList rhs) pure nothrow @safe
{
	return IndexList(lhs._list ~ rhs._list);
}

IndexList concat(in IndexList lhs, const(Index)[] indices...) pure nothrow @safe
{
	return IndexList(lhs._list ~ indices);
}

struct DataStorage(Type)
{
	Type[] data_list;
	size_t[] generation_list;

	this(in Type[] data_list) pure nothrow @safe
	{
		this.data_list = data_list.dup;
		this.generation_list = new size_t[](data_list.length);
		return;
	}

	this(in Type[] data_list, in size_t[] generation_list) pure nothrow @safe
	{
		this.data_list = data_list.dup;
		this.generation_list = generation_list.dup;
		return;
	}

	invariant
	{
		assert(this.data_list.length == this.generation_list.length);
	}

	DataStorage!Type dup() const scope pure nothrow @safe
	{
		DataStorage!Type ret;
		ret = DataStorage(this.data_list, this.generation_list);
		return ret;
	}
	// property
	@property inout(Type[]) list() inout pure nothrow @nogc @safe
	{
		return data_list;
	}

	@property bool is_empty() const scope pure nothrow @nogc @safe
	{
		return this.data_list.length == 0;
	}

	@property size_t count() const scope pure nothrow @nogc @safe
	{
		return this.data_list.length;
	}

	bool valid_index(in Index i) const scope pure nothrow @nogc @safe
	{
		return i.index < this.data_list.length
			&& i.index < this.generation_list.length
			&& i.generation == this.generation_list[i.index];
	}

	// refer
	ref inout(Type) opIndex(in Index i) inout pure nothrow @nogc @safe
	{
		return this.index(i);
	}

	ref inout(Type) index(in Index i) inout pure nothrow @nogc @safe
	{
		assert(this.valid_index(i));
		return this.data_list[i.index];
	}

	ref inout(Type) opIndex(in size_t i) inout pure nothrow @nogc @safe
	{
		return this.index(i);
	}

	ref inout(Type) index(in size_t i) inout pure nothrow @nogc @safe
	{
		return this.data_list[i];
	}

	Type[] opSlice(in size_t i_1, in size_t i_2) pure nothrow @nogc @safe
	{
		return this.slice(i_1, i_2);
	}

	Type[] slice(in size_t i_1, in size_t i_2) pure nothrow @nogc @safe
	{
		return this.data_list[i_1 .. i_2];
	}
	// binary
	DataStorage!Type opBinary(string op : "~")(in DataStorage!Type rhs) pure nothrow @safe
	{
		return concat(this, rhs);
	}
	// mutation
}

DataStorage!Type concat(Type)(in DataStorage!Type lhs, in DataStorage!Type rhs) pure nothrow @safe
{
	DataStorage!Type ret = DataStorage!Type(
		lhs.data_list ~ rhs.data_list,
		lhs.generation_list ~ rhs.generation_list,
	);
	return ret;
}

struct Index
{
	private size_t _physical_index;
	private size_t _generation;

	this(in size_t physical_index, in size_t generation = 0) pure nothrow @nogc @safe
	{
		this._physical_index = physical_index;
		this._generation = generation;
		return;
	}

	@property inout(size_t) index() inout pure nothrow @nogc @safe
	{
		return this._physical_index;
	}

	@property inout(size_t) generation() inout pure nothrow @nogc @safe
	{
		return this._generation;
	}

	bool opEquals(const Index other) const scope pure nothrow @nogc @safe
	{
		return equal(this, other);
	}

	int opCmp(in Index rhs) const scope pure nothrow @nogc @safe
	{
		if (this.index != rhs.index)
		{
			return (this.index > rhs.index) - (this.index < rhs.index);
		}
		return (this.generation > rhs.generation) - (this.generation < rhs.generation);
	}

	size_t toHash() const scope pure nothrow @nogc @safe
	{
		return hashOf(this.generation, hashOf(this.index));
	}
}

bool equal(in Index lhs, in Index rhs) pure nothrow @nogc @safe
{
	return lhs.index == rhs.index && lhs.generation == rhs.generation;
}

unittest
{
	struct S
	{
		int a;
	}

	IndirectArray!(S) indirect_list;

	// property
	assert(IndirectArray!S().count == 0);
	assert(IndirectArray!S().is_empty);
	assert(IndirectArray!S([0, 1, 2], [S(0), S(1), S(2),]).count == 3);
	assert(IndirectArray!S([0, 1, 2], [S(0), S(1), S(2),]).is_empty == false);
	// refer
	assert(IndirectArray!S([2, 1, 0], [S(0), S(1), S(2),])[0] == S(2));
	assert(
		IndirectArray!S([1u, 2, 0,], [S(2), S(0), S(1),])
			== IndirectArray!S([2u, 0, 1,], [S(1), S(2), S(0),])
	);
	assert(
		IndirectArray!S([2, 1, 0], [S(0), S(1), S(2),]) == [S(2), S(1), S(0),]
	);
	// mutation
	indirect_list = IndirectArray!S([0u, 1,], [S(0), S(1),]).clear();
	assert(indirect_list.count == 0 && indirect_list.is_empty);
	assert(IndirectArray!S([0u, 1,], [S(3), S(1),])
			~ IndirectArray!S([0,], [S(4)]) == [S(3), S(1), S(4),]);
	assert(
		IndirectArray!S([0u, 1, 2, 3, 4], [S(0), S(1), S(2), S(3), S(4)])
			.remove(0, 2, 4)
			== [S(1), S(3)]
	);
	indirect_list = IndirectArray!S([0u, 1, 2, 3], [S(0), S(1), S(2), S(3)]);

	assert(
		IndirectArray!S([0u, 1, 2, 3], [S(0), S(1), S(2), S(3)])
			.swap(0, 1)
			.swap(2, 3)
			== [S(1), S(0), S(3), S(2)]
	);
	indirect_list.sort();
	assert(indirect_list[0] == S(0) && indirect_list[1] == S(1)
			&& indirect_list[2] == S(2) && indirect_list[3] == S(3));

}
