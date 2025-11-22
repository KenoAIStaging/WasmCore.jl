# Core WebAssembly Types
# Based on WebAssembly Core Specification 2.0 + GC Extensions

export ValType, NumType, VecType, RefType, HeapType
export FuncType, TableType, MemType, GlobalType
export Limits, Mutability

# Numeric types (MVP)
@enum NumType::UInt8 begin
    I32 = 0x7F
    I64 = 0x7E
    F32 = 0x7D
    F64 = 0x7C
end

# Vector type (SIMD)
@enum VecType::UInt8 begin
    V128 = 0x7B
end

# Heap types for references (GC extension)
abstract type HeapType end

struct FuncHeap <: HeapType end
struct ExternHeap <: HeapType end
struct AnyHeap <: HeapType end
struct EqHeap <: HeapType end
struct I31Heap <: HeapType end
struct StructHeap <: HeapType end
struct ArrayHeap <: HeapType end
struct NoneHeap <: HeapType end
struct NoExternHeap <: HeapType end
struct NoFuncHeap <: HeapType end
struct ConcreteHeap <: HeapType
    idx::Int32  # Type index
end

# Reference types (with nullability for GC)
struct RefType
    nullable::Bool
    heap_type::HeapType
end

# Value types - union of all value types
const ValType = Union{NumType, VecType, RefType}

# Convenience constructors for reference types
const funcref = RefType(true, FuncHeap())
const externref = RefType(true, ExternHeap())
const anyref = RefType(true, AnyHeap())
const eqref = RefType(true, EqHeap())
const i31ref = RefType(true, I31Heap())
const structref = RefType(true, StructHeap())
const arrayref = RefType(true, ArrayHeap())
const nullref = RefType(true, NoneHeap())
const nullexternref = RefType(true, NoExternHeap())
const nullfuncref = RefType(true, NoFuncHeap())

# Result types
const ResultType = Vector{ValType}

# Function types
struct FuncType
    params::ResultType
    results::ResultType
end

# Limits for tables and memories
struct Limits
    min::UInt32
    max::Union{Nothing, UInt32}
end

# Mutability
@enum Mutability::UInt8 begin
    Const = 0x00
    Var = 0x01
end

# Table types
struct TableType
    limits::Limits
    elem_type::RefType
end

# Memory types
struct MemType
    limits::Limits
end

# Global types
struct GlobalType
    mut::Mutability
    val_type::ValType
end

# Composite types for GC

# Struct field
struct FieldType
    mut::Mutability
    val_type::ValType
end

# Struct type (GC)
struct StructType
    fields::Vector{FieldType}
end

# Array type (GC)
struct ArrayType
    elem_type::FieldType
end

# Composite type definition
@enum TypeForm::UInt8 begin
    FuncForm = 0x60
    StructForm = 0x5F
    ArrayForm = 0x5E
end

struct CompositeType
    form::TypeForm
    type_def::Union{FuncType, StructType, ArrayType}
end

# Subtyping information (GC)
struct SubType
    final::Bool
    super_types::Vector{Int32}  # Indices of super types
    composite::CompositeType
end

# Recursive type group (GC)
struct RecType
    types::Vector{SubType}
end
