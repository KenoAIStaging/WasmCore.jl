# High-level module builder API

# Exports are handled in WasmCore.jl
# export ModuleBuilder, @functype, @structtype, @arraytype
# export add_func!, add_memory!, add_table!, add_global!, add_export!
# export func, memory, table, global_var, export_func

"""
    ModuleBuilder

Fluent builder for constructing WebAssembly modules.
"""
mutable struct ModuleBuilder
    wasm_module::WasmModule
    type_cache::Dict{Any, Int32}

    ModuleBuilder() = new(WasmModule(), Dict())
end

"""
    @functype(params..., results...)

Macro to create a function type with cleaner syntax.

Example: @functype [I32, I32] => [I32]
"""
macro functype(expr)
    if expr.head == :call && expr.args[1] == :(=>)
        params = expr.args[2]
        results = expr.args[3]

        # Convert arrays to vectors
        param_list = params.head == :vect ? params.args : [params]
        result_list = results.head == :vect ? results.args : [results]

        return quote
            FuncType(
                ValType[$(esc.(param_list)...)],
                ValType[$(esc.(result_list)...)]
            )
        end
    else
        error("Invalid @functype syntax. Use: @functype [params...] => [results...]")
    end
end

"""
    @structtype(fields...)

Macro to create a struct type with cleaner syntax.

Example: @structtype (I32, Const), (anyref, Var)
"""
macro structtype(fields...)
    field_exprs = []
    for field in fields
        if field isa Expr && field.head == :tuple && length(field.args) == 2
            typ, mut = field.args
            push!(field_exprs, :(FieldType($(esc(mut)), $(esc(typ)))))
        else
            error("Invalid field specification. Use (type, mutability)")
        end
    end

    return quote
        StructType([$(field_exprs...)])
    end
end

"""
    @arraytype(elem_type, mutability)

Macro to create an array type.

Example: @arraytype I32 Var
"""
macro arraytype(elem_type, mutability)
    return quote
        ArrayType(FieldType($(esc(mutability)), $(esc(elem_type))))
    end
end

"""
    add_or_get_type!(builder::ModuleBuilder, type) -> Int32

Add a type to the module or get its existing index.
"""
function add_or_get_type!(builder::ModuleBuilder, type)
    if haskey(builder.type_cache, type)
        return builder.type_cache[type]
    end

    idx = add_type!(builder.wasm_module, type)
    builder.type_cache[type] = Int32(idx)
    return Int32(idx)
end

"""
    func(builder::ModuleBuilder, type::FuncType, locals::Vector, body::Vector{Instruction})

Add a function to the module.
"""
function func(builder::ModuleBuilder, type::FuncType, locals::Vector{Tuple{UInt32, ValType}}, body::Vector{Instruction})
    type_idx = add_or_get_type!(builder, type)
    wasm_func = WasmFunction(UInt32(type_idx), locals, body)
    return add_function!(builder.wasm_module, wasm_func)
end

"""
    func(builder::ModuleBuilder, params::Vector{ValType}, results::Vector{ValType}, locals::Vector, body::Vector{Instruction})

Add a function with inline type specification.
"""
function func(builder::ModuleBuilder, params::Vector{ValType}, results::Vector{ValType},
              locals::Vector{Tuple{UInt32, ValType}}, body::Vector{Instruction})
    ft = FuncType(params, results)
    return func(builder, ft, locals, body)
end

"""
    memory(builder::ModuleBuilder, min::UInt32, max::Union{Nothing, UInt32} = nothing)

Add a memory to the module.
"""
function memory(builder::ModuleBuilder, min::UInt32, max::Union{Nothing, UInt32} = nothing)
    mem = WasmMemory(MemType(Limits(min, max)))
    return add_memory!(builder.wasm_module, mem)
end

"""
    table(builder::ModuleBuilder, elem_type::RefType, min::UInt32, max::Union{Nothing, UInt32} = nothing)

Add a table to the module.
"""
function table(builder::ModuleBuilder, elem_type::RefType, min::UInt32, max::Union{Nothing, UInt32} = nothing)
    tbl = WasmTable(TableType(Limits(min, max), elem_type))
    return add_table!(builder.wasm_module, tbl)
end

"""
    global_var(builder::ModuleBuilder, type::ValType, mut::Mutability, init::Vector{Instruction})

Add a global variable to the module.
"""
function global_var(builder::ModuleBuilder, type::ValType, mut::Mutability, init::Vector{Instruction})
    glob = WasmGlobal(GlobalType(mut, type), init)
    return add_global!(builder.wasm_module, glob)
end

"""
    export_func(builder::ModuleBuilder, name::String, func_idx::UInt32)

Export a function from the module.
"""
function export_func(builder::ModuleBuilder, name::String, func_idx::UInt32)
    exp = ExportDesc(name, FuncExport, func_idx)
    return add_export!(builder.wasm_module, exp)
end

"""
    export_memory(builder::ModuleBuilder, name::String, mem_idx::UInt32)

Export a memory from the module.
"""
function export_memory(builder::ModuleBuilder, name::String, mem_idx::UInt32)
    exp = ExportDesc(name, MemExport, mem_idx)
    return add_export!(builder.wasm_module, exp)
end

"""
    export_table(builder::ModuleBuilder, name::String, table_idx::UInt32)

Export a table from the module.
"""
function export_table(builder::ModuleBuilder, name::String, table_idx::UInt32)
    exp = ExportDesc(name, TableExport, table_idx)
    return add_export!(builder.wasm_module, exp)
end

"""
    export_global(builder::ModuleBuilder, name::String, global_idx::UInt32)

Export a global from the module.
"""
function export_global(builder::ModuleBuilder, name::String, global_idx::UInt32)
    exp = ExportDesc(name, GlobalExport, global_idx)
    return add_export!(builder.wasm_module, exp)
end

"""
    build(builder::ModuleBuilder) -> WasmModule

Get the completed module from the builder.
"""
function build(builder::ModuleBuilder)
    return builder.wasm_module
end

# Convenience instruction constructors
i32_const(val::Int32) = ConstInstr(I32, val)
i64_const(val::Int64) = ConstInstr(I64, val)
f32_const(val::Float32) = ConstInstr(F32, val)
f64_const(val::Float64) = ConstInstr(F64, val)

local_get(idx::UInt32) = LocalInstr(OP_LOCAL_GET, idx)
local_set(idx::UInt32) = LocalInstr(OP_LOCAL_SET, idx)
local_tee(idx::UInt32) = LocalInstr(OP_LOCAL_TEE, idx)

global_get(idx::UInt32) = GlobalInstr(OP_GLOBAL_GET, idx)
global_set(idx::UInt32) = GlobalInstr(OP_GLOBAL_SET, idx)

call(idx::UInt32) = CallInstr(OP_CALL, idx)

i32_add() = SimpleInstr(OP_I32_ADD)
i32_sub() = SimpleInstr(OP_I32_SUB)
i32_mul() = SimpleInstr(OP_I32_MUL)
i32_eq() = SimpleInstr(OP_I32_EQ)
i32_lt_s() = SimpleInstr(OP_I32_LT_S)

i64_add() = SimpleInstr(OP_I64_ADD)
i64_sub() = SimpleInstr(OP_I64_SUB)
i64_mul() = SimpleInstr(OP_I64_MUL)

f32_add() = SimpleInstr(OP_F32_ADD)
f32_sub() = SimpleInstr(OP_F32_SUB)
f32_mul() = SimpleInstr(OP_F32_MUL)
f32_div() = SimpleInstr(OP_F32_DIV)

f64_add() = SimpleInstr(OP_F64_ADD)
f64_sub() = SimpleInstr(OP_F64_SUB)
f64_mul() = SimpleInstr(OP_F64_MUL)
f64_div() = SimpleInstr(OP_F64_DIV)

drop() = SimpleInstr(OP_DROP)
unreachable() = SimpleInstr(OP_UNREACHABLE)

# GC instruction constructors
struct_new(type_idx::UInt32) = StructNewInstr(GC_STRUCT_NEW, type_idx)
struct_new_default(type_idx::UInt32) = StructNewInstr(GC_STRUCT_NEW_DEFAULT, type_idx)
struct_get(type_idx::UInt32, field_idx::UInt32) = StructGetInstr(GC_STRUCT_GET, type_idx, field_idx)
struct_get_s(type_idx::UInt32, field_idx::UInt32) = StructGetInstr(GC_STRUCT_GET_S, type_idx, field_idx)
struct_get_u(type_idx::UInt32, field_idx::UInt32) = StructGetInstr(GC_STRUCT_GET_U, type_idx, field_idx)
struct_set(type_idx::UInt32, field_idx::UInt32) = StructSetInstr(type_idx, field_idx)

array_new(type_idx::UInt32) = ArrayNewInstr(GC_ARRAY_NEW, type_idx)
array_new_default(type_idx::UInt32) = ArrayNewInstr(GC_ARRAY_NEW_DEFAULT, type_idx)
array_new_fixed(type_idx::UInt32, length::UInt32) = ArrayNewFixedInstr(type_idx, length)
array_get(type_idx::UInt32) = ArrayGetInstr(GC_ARRAY_GET, type_idx)
array_get_s(type_idx::UInt32) = ArrayGetInstr(GC_ARRAY_GET_S, type_idx)
array_get_u(type_idx::UInt32) = ArrayGetInstr(GC_ARRAY_GET_U, type_idx)
array_set(type_idx::UInt32) = ArraySetInstr(type_idx)
array_len() = ArrayLenInstr()

ref_null(heap_type::HeapType) = RefNullInstr(heap_type)
ref_func(func_idx::UInt32) = RefFuncInstr(func_idx)
ref_is_null() = SimpleInstr(OP_REF_IS_NULL)
ref_as_non_null() = SimpleInstr(OP_REF_AS_NON_NULL)
ref_eq() = SimpleInstr(OP_REF_EQ)

ref_test(heap_type::HeapType) = RefTestInstr(GC_REF_TEST, heap_type)
ref_test_null(heap_type::HeapType) = RefTestInstr(GC_REF_TEST_NULL, heap_type)
ref_cast(heap_type::HeapType) = RefCastInstr(GC_REF_CAST, heap_type)
ref_cast_null(heap_type::HeapType) = RefCastInstr(GC_REF_CAST_NULL, heap_type)

ref_i31() = RefI31Instr()
i31_get_s() = I31GetInstr(GC_I31_GET_S)
i31_get_u() = I31GetInstr(GC_I31_GET_U)
