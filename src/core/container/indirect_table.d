module core.container.indirect_table;

import dulse.core.container.indirect_array;
import std.meta : staticMap;
import std.typecons : Tuple, Nullable;

struct IndirectTable(TypeSeq...)
{
	IndexList index_list;
	RecordTable!(TypeSeq.length) record_table;
	Tuple!(staticMap!(to_storage, TypeSeq)) data_table;

	this(size_t[] indices...)
	{
		this.index_list = IndexList(indices);
		return;
	}
	// property
	size_t count_index()
	{
		return index_list.count;
	}

	size_t count_record()
	{
		return this.record_table.count;
	}

	size_t count_record(size_t index)
	{
		return this.record_table.count(index);
	}

	// refer
	size_t[] records(Index index)
	{
		return this.record_table.refer(index.index);
	}
}

struct RecordTable(size_t type_count)
{
	size_t[][] table;

	size_t count()
	{
		return this.table.length;
	}

	size_t count(size_t index)
	{
		return (this.table[index]!is null) ? this.table[index].length : 0;
	}

	// refer
	size_t[] opIndex(size_t index)
	{
		return this.refer(index);
	}

	size_t[] refer(size_t index)
	{
		return (this.table[index]!is null)
			? this.table[index] : null;
	}

	// mutation
	ref typeof(this) register(size_t index,)
	{
		this.table[index] = new size_t[](0);
		return this;
	}

	ref typeof(this) unregister(size_t index)
	{
		this.table[index] = null;
		return this;
	}

}

struct Indi
{

}

template to_storage(Type)
{
	alias to_storage = DataStorage!Type;
}

unittest
{
	struct S
	{
		int a;
	}

	struct T
	{
		int a;
	}

	IndirectTable!(S, T) table;
	table = IndirectTable!(S, T)(0, 1, 2, 3);

	assert(table.count_index == 4);
	//assert(table.count_element == 2);

}
