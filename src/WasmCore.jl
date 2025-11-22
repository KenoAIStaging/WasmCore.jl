module WasmCore

# Core types
include("types/core.jl")

# Instructions (must come before module.jl which uses Instruction)
include("instructions/opcodes.jl")

# Module types (depends on Instruction)
include("types/module.jl")

# Binary format
include("binary/leb128.jl")
include("binary/encode.jl")
include("binary/module_encode.jl")

# Builder API
include("builder/builder.jl")

# WAT parser
include("wat/parser.jl")

# Re-export main functionality
export WasmModule, ModuleBuilder
export NumType, I32, I64, F32, F64
export VecType, V128
export RefType, HeapType
export FuncType, StructType, ArrayType, RecType
export TableType, MemType, GlobalType
export Limits, Mutability, Const, Var
export FieldType, SubType, CompositeType

# Reference types
export funcref, externref, anyref, eqref, i31ref, structref, arrayref
export nullref, nullexternref, nullfuncref
export FuncHeap, ExternHeap, AnyHeap, EqHeap, I31Heap, StructHeap, ArrayHeap
export NoneHeap, NoExternHeap, NoFuncHeap, ConcreteHeap

# Instructions
export Instruction, SimpleInstr, BlockInstr, IfInstr
export BrInstr, BrTableInstr, CallInstr, CallIndirectInstr
export LocalInstr, GlobalInstr, MemoryInstr, ConstInstr
export RefNullInstr, RefFuncInstr
export StructNewInstr, StructGetInstr, StructSetInstr
export ArrayNewInstr, ArrayGetInstr, ArraySetInstr, ArrayLenInstr
export RefTestInstr, RefCastInstr
export RefI31Instr, I31GetInstr

# Instruction builders
export i32_const, i64_const, f32_const, f64_const
export local_get, local_set, local_tee
export global_get, global_set
export call
export i32_add, i32_sub, i32_mul, i32_eq, i32_lt_s
export i64_add, i64_sub, i64_mul
export f32_add, f32_sub, f32_mul, f32_div
export f64_add, f64_sub, f64_mul, f64_div
export drop, unreachable
export struct_new, struct_new_default, struct_get, struct_get_s, struct_get_u, struct_set
export array_new, array_new_default, array_new_fixed
export array_get, array_get_s, array_get_u, array_set, array_len
export ref_null, ref_func, ref_is_null, ref_as_non_null, ref_eq
export ref_test, ref_test_null, ref_cast, ref_cast_null
export ref_i31, i31_get_s, i31_get_u

# Module construction
export WasmFunction, WasmGlobal, WasmMemory, WasmTable
export WasmElement, WasmData
export ImportDesc, ExportDesc
export ExportKind, FuncExport, TableExport, MemExport, GlobalExport

# Builder API
export ModuleBuilder, build
export @functype, @structtype, @arraytype
export func, memory, table, global_var
export export_func, export_memory, export_table, export_global
export add_or_get_type!

# Binary encoding
export encode_module, write_module
export encode_uleb128, decode_uleb128, encode_sleb128, decode_sleb128

# WAT parser
export parse_wat, @wat_str

end # module WasmCore
