module core.container.indirect_list;

import std.algorithm : map, _remove = remove, sort, SwapStrategy;
import std.array : array;
import std.meta : allSatisfy;
import std.traits : isIntegral;
import core.stdcpp.type_traits;

struct IndirectArray(Type)
{
	IndexList index_list;
	size_t[] generation_list;
	Type[] data_list;

	this(Index[] index_list, Type[] data_list)
	{
		this.index_list = IndexList(index_list);
		this.data_list = data_list;
		return;
	}

	this(size_t[] index_list, Type[] data_list)
	{
		this.index_list = IndexList(index_list);
		this.data_list = data_list;
		return;
	}

	ref IndexList indices() pure nothrow @nogc @safe
	{
		return this.index_list;
	}

	ref Type[] data() pure nothrow @nogc @safe
	{
		return this.data_list;
	}

	bool is_empty() const pure nothrow @nogc @safe
	{
		return this.index_list.is_empty;
	}

	size_t count() const pure nothrow @nogc @safe
	{
		return this.index_list.count;
	}

	size_t count_data() pure nothrow @nogc @safe
	{
		return this.data_list.length;
	}

	Type opIndex(in size_t l_index) const pure nothrow @nogc @safe
	{
		return this.index(l_index);
	}

	Type opIndex(in Index index) const pure nothrow @nogc @safe
	{
		return this.index(index);
	}

	Type index(in size_t l_index) const pure nothrow @nogc @safe
	{
		return this.data_list[index_list[l_index].index];
	}

	Type index(in Index index) const pure nothrow @nogc @safe
	{
		return this.data_list[index._physical_index];
	}

	ref Index index_of(in size_t rel_index) pure nothrow @nogc @safe
	{
		return this.index_list.list[rel_index];
	}

	size_t opDollar() const pure nothrow @nogc @safe
	{
		return this.index_list.opDollar();
	}

	int opApply(scope int delegate(ref Type) dg)
	{
		foreach (ref Index _index; this.index_list.list)
		{
			scope int result = dg(this.data_list[_index.index]);
			if (result)
			{
				return result;
			}
		}
		return 0;
	}
	// mutation
	// 
	Type opIndexAssign(Type value, in size_t index)
	{
		this.data_list[this.index_list[index].index] = value;
		return value;
	}

	ref typeof(this) add(Type[] data...) pure nothrow @safe
	{
		this.data_list ~= data;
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

}

struct IndexList
{
	Index[] _list;

	this(Index[] index_list)
	{
		this._list = index_list;
		return;
	}

	this(size_t[] index_list)
	{
		this._list = index_list.map!(index => Index(index)).array();
		return;
	}
	// self
	@property ref Index[] list() return pure nothrow @nogc @safe
	{
		return this._list;
	}
	// property
	@property size_t count() const pure nothrow @nogc @safe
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

	// refer 
	inout(Index) opIndex(in size_t index) inout pure nothrow @nogc @safe
	{
		return this._list[index];
	}

	// mutation
	ref typeof(this) clear() return pure nothrow @nogc @safe
	{
		this._list = [];
		return this;
	}

	ref typeof(this) add()(scope Index[] indices...) pure nothrow @nogc @safe
	{
		this._list ~= indices;
		return this;
	}

	ref typeof(this) remove()(scope size_t[] indices...) pure nothrow @nogc @safe
	{
		foreach_reverse (_index; indices.sort)
		{
			foreach (_i_2; _index .. this._list.length - 1u)
			{
				this._list[_i_2] = this._list[_i_2 + 1u];
			}
			this._list = this._list[0..$-1]; 
		}
		return this;
	}

	ref typeof(this) swap(in size_t i_1, in size_t i_2) return pure nothrow @nogc @safe
	{
		scope Index buf;
		buf = this._list[i_1];
		this._list[i_1] = this._list[i_2];
		this._list[i_2] = buf;
		return this;
	}
}

struct Index
{
	size_t _physical_index;
	size_t _generation;

	this(in size_t physical_index, in size_t generation = 0)
	{
		this._physical_index = physical_index;
		this._generation = generation;
		return;
	}

	@property inout(size_t) index() inout pure nothrow @nogc @safe
	{
		return this._physical_index;
	}

	@property size_t generation() pure nothrow @nogc @safe
	{
		return this._generation;
	}

}

unittest
{
	struct S
	{
		int a;
	}

	IndirectArray!(S) indirect_list;
	assert(indirect_list.count == 0);
	assert(indirect_list.is_empty);

	indirect_list = IndirectArray!S([0u, 1, 2, 3], [S(0), S(1), S(2), S(3)]);
	assert(indirect_list.count == 4);
	assert(!indirect_list.is_empty);
	assert(indirect_list[0] == S(0) && indirect_list[1] == S(1)
			&& indirect_list[2] == S(2) && indirect_list[3] == S(3));
	indirect_list.swap(0, 1)
		.swap(2, 3);
	assert(indirect_list[0] == S(1) && indirect_list[1] == S(0)
			&& indirect_list[2] == S(3) && indirect_list[3] == S(2));
	indirect_list.remove(0, 2);
	assert(indirect_list.count == 2);
	assert(indirect_list[0] == S(0) && indirect_list[1] == S(2));
}
