# WebAssembly Instructions and Opcodes
# Based on WebAssembly Core Specification 2.0 + GC Extensions

export Instruction, Opcode

abstract type Instruction end

# Base instruction with opcode
struct SimpleInstr <: Instruction
    opcode::UInt8
end

# Instructions with immediate operands
struct BlockInstr <: Instruction
    opcode::UInt8
    blocktype::Union{Int64, ValType, FuncType}  # Can be type index or inline type
    instructions::Vector{Instruction}
end

struct IfInstr <: Instruction
    blocktype::Union{Int64, ValType, FuncType}
    then_instrs::Vector{Instruction}
    else_instrs::Vector{Instruction}
end

struct BrInstr <: Instruction
    opcode::UInt8
    label_idx::UInt32
end

struct BrTableInstr <: Instruction
    label_indices::Vector{UInt32}
    default_idx::UInt32
end

struct CallInstr <: Instruction
    opcode::UInt8
    func_idx::UInt32
end

struct CallIndirectInstr <: Instruction
    type_idx::UInt32
    table_idx::UInt32
end

struct LocalInstr <: Instruction
    opcode::UInt8
    local_idx::UInt32
end

struct GlobalInstr <: Instruction
    opcode::UInt8
    global_idx::UInt32
end

struct MemoryInstr <: Instruction
    opcode::UInt8
    align::UInt32
    offset::UInt32
end

struct MemorySizeInstr <: Instruction
    mem_idx::UInt32
end

struct MemoryGrowInstr <: Instruction
    mem_idx::UInt32
end

struct ConstInstr <: Instruction
    type::NumType
    value::Union{Int32, Int64, Float32, Float64}
end

struct RefNullInstr <: Instruction
    heap_type::HeapType
end

struct RefFuncInstr <: Instruction
    func_idx::UInt32
end

struct TableInstr <: Instruction
    opcode::UInt8
    table_idx::UInt32
end

struct TableInitInstr <: Instruction
    elem_idx::UInt32
    table_idx::UInt32
end

struct ElemDropInstr <: Instruction
    elem_idx::UInt32
end

# GC Instructions

struct StructNewInstr <: Instruction
    opcode::UInt8  # 0xFB 0x00 = struct.new, 0xFB 0x01 = struct.new_default
    type_idx::UInt32
end

struct StructGetInstr <: Instruction
    opcode::UInt8  # 0xFB 0x02 = struct.get, 0xFB 0x03 = struct.get_s, 0xFB 0x04 = struct.get_u
    type_idx::UInt32
    field_idx::UInt32
end

struct StructSetInstr <: Instruction
    type_idx::UInt32
    field_idx::UInt32
end

struct ArrayNewInstr <: Instruction
    opcode::UInt8  # 0xFB 0x06 = array.new, 0xFB 0x07 = array.new_default, etc.
    type_idx::UInt32
end

struct ArrayNewFixedInstr <: Instruction
    type_idx::UInt32
    length::UInt32
end

struct ArrayGetInstr <: Instruction
    opcode::UInt8  # 0xFB 0x0B = array.get, 0xFB 0x0C = array.get_s, 0xFB 0x0D = array.get_u
    type_idx::UInt32
end

struct ArraySetInstr <: Instruction
    type_idx::UInt32
end

struct ArrayLenInstr <: Instruction end

struct ArrayFillInstr <: Instruction
    type_idx::UInt32
end

struct ArrayCopyInstr <: Instruction
    dest_type_idx::UInt32
    src_type_idx::UInt32
end

struct ArrayInitDataInstr <: Instruction
    type_idx::UInt32
    data_idx::UInt32
end

struct ArrayInitElemInstr <: Instruction
    type_idx::UInt32
    elem_idx::UInt32
end

struct RefTestInstr <: Instruction
    opcode::UInt8  # 0xFB 0x14 = ref.test, 0xFB 0x15 = ref.test null
    heap_type::HeapType
end

struct RefCastInstr <: Instruction
    opcode::UInt8  # 0xFB 0x16 = ref.cast, 0xFB 0x17 = ref.cast null
    heap_type::HeapType
end

struct BrOnCastInstr <: Instruction
    opcode::UInt8  # 0xFB 0x18 = br_on_cast, 0xFB 0x19 = br_on_cast_fail
    label_idx::UInt32
    from_type::HeapType
    to_type::HeapType
end

struct ExternConvertInstr <: Instruction
    opcode::UInt8  # 0xFB 0x1A = any.convert_extern, 0xFB 0x1B = extern.convert_any
end

struct RefI31Instr <: Instruction end
struct I31GetInstr <: Instruction
    opcode::UInt8  # 0xFB 0x1C = i31.get_s, 0xFB 0x1D = i31.get_u
end

# Opcode constants for reference

# Control flow opcodes
const OP_UNREACHABLE = 0x00
const OP_NOP = 0x01
const OP_BLOCK = 0x02
const OP_LOOP = 0x03
const OP_IF = 0x04
const OP_ELSE = 0x05
const OP_END = 0x0B
const OP_BR = 0x0C
const OP_BR_IF = 0x0D
const OP_BR_TABLE = 0x0E
const OP_RETURN = 0x0F
const OP_CALL = 0x10
const OP_CALL_INDIRECT = 0x11

# Reference opcodes
const OP_REF_NULL = 0xD0
const OP_REF_IS_NULL = 0xD1
const OP_REF_FUNC = 0xD2
const OP_REF_EQ = 0xD3
const OP_REF_AS_NON_NULL = 0xD4

# Parametric opcodes
const OP_DROP = 0x1A
const OP_SELECT = 0x1B
const OP_SELECT_T = 0x1C

# Local/global opcodes
const OP_LOCAL_GET = 0x20
const OP_LOCAL_SET = 0x21
const OP_LOCAL_TEE = 0x22
const OP_GLOBAL_GET = 0x23
const OP_GLOBAL_SET = 0x24

# Table opcodes
const OP_TABLE_GET = 0x25
const OP_TABLE_SET = 0x26
const OP_TABLE_INIT = 0xFC_00
const OP_ELEM_DROP = 0xFC_01
const OP_TABLE_COPY = 0xFC_0E
const OP_TABLE_GROW = 0xFC_0F
const OP_TABLE_SIZE = 0xFC_10
const OP_TABLE_FILL = 0xFC_11

# Memory opcodes
const OP_I32_LOAD = 0x28
const OP_I64_LOAD = 0x29
const OP_F32_LOAD = 0x2A
const OP_F64_LOAD = 0x2B
const OP_I32_LOAD8_S = 0x2C
const OP_I32_LOAD8_U = 0x2D
const OP_I32_LOAD16_S = 0x2E
const OP_I32_LOAD16_U = 0x2F
const OP_I64_LOAD8_S = 0x30
const OP_I64_LOAD8_U = 0x31
const OP_I64_LOAD16_S = 0x32
const OP_I64_LOAD16_U = 0x33
const OP_I64_LOAD32_S = 0x34
const OP_I64_LOAD32_U = 0x35
const OP_I32_STORE = 0x36
const OP_I64_STORE = 0x37
const OP_F32_STORE = 0x38
const OP_F64_STORE = 0x39
const OP_I32_STORE8 = 0x3A
const OP_I32_STORE16 = 0x3B
const OP_I64_STORE8 = 0x3C
const OP_I64_STORE16 = 0x3D
const OP_I64_STORE32 = 0x3E
const OP_MEMORY_SIZE = 0x3F
const OP_MEMORY_GROW = 0x40
const OP_MEMORY_INIT = 0xFC_08
const OP_DATA_DROP = 0xFC_09
const OP_MEMORY_COPY = 0xFC_0A
const OP_MEMORY_FILL = 0xFC_0B

# Numeric opcodes (i32)
const OP_I32_CONST = 0x41
const OP_I64_CONST = 0x42
const OP_F32_CONST = 0x43
const OP_F64_CONST = 0x44

const OP_I32_EQZ = 0x45
const OP_I32_EQ = 0x46
const OP_I32_NE = 0x47
const OP_I32_LT_S = 0x48
const OP_I32_LT_U = 0x49
const OP_I32_GT_S = 0x4A
const OP_I32_GT_U = 0x4B
const OP_I32_LE_S = 0x4C
const OP_I32_LE_U = 0x4D
const OP_I32_GE_S = 0x4E
const OP_I32_GE_U = 0x4F

# i64 comparison
const OP_I64_EQZ = 0x50
const OP_I64_EQ = 0x51
const OP_I64_NE = 0x52
const OP_I64_LT_S = 0x53
const OP_I64_LT_U = 0x54
const OP_I64_GT_S = 0x55
const OP_I64_GT_U = 0x56
const OP_I64_LE_S = 0x57
const OP_I64_LE_U = 0x58
const OP_I64_GE_S = 0x59
const OP_I64_GE_U = 0x5A

# f32/f64 comparison
const OP_F32_EQ = 0x5B
const OP_F32_NE = 0x5C
const OP_F32_LT = 0x5D
const OP_F32_GT = 0x5E
const OP_F32_LE = 0x5F
const OP_F32_GE = 0x60

const OP_F64_EQ = 0x61
const OP_F64_NE = 0x62
const OP_F64_LT = 0x63
const OP_F64_GT = 0x64
const OP_F64_LE = 0x65
const OP_F64_GE = 0x66

# i32 arithmetic
const OP_I32_CLZ = 0x67
const OP_I32_CTZ = 0x68
const OP_I32_POPCNT = 0x69
const OP_I32_ADD = 0x6A
const OP_I32_SUB = 0x6B
const OP_I32_MUL = 0x6C
const OP_I32_DIV_S = 0x6D
const OP_I32_DIV_U = 0x6E
const OP_I32_REM_S = 0x6F
const OP_I32_REM_U = 0x70
const OP_I32_AND = 0x71
const OP_I32_OR = 0x72
const OP_I32_XOR = 0x73
const OP_I32_SHL = 0x74
const OP_I32_SHR_S = 0x75
const OP_I32_SHR_U = 0x76
const OP_I32_ROTL = 0x77
const OP_I32_ROTR = 0x78

# i64 arithmetic (0x79-0x8A similar pattern)
const OP_I64_ADD = 0x7C
const OP_I64_SUB = 0x7D
const OP_I64_MUL = 0x7E

# f32 arithmetic
const OP_F32_ADD = 0x92
const OP_F32_SUB = 0x93
const OP_F32_MUL = 0x94
const OP_F32_DIV = 0x95

# f64 arithmetic
const OP_F64_ADD = 0xA0
const OP_F64_SUB = 0xA1
const OP_F64_MUL = 0xA2
const OP_F64_DIV = 0xA3

# Conversions
const OP_I32_WRAP_I64 = 0xA7
const OP_I64_EXTEND_I32_S = 0xAC
const OP_I64_EXTEND_I32_U = 0xAD

# GC opcode prefix
const OP_GC_PREFIX = 0xFB

# GC opcodes (after 0xFB prefix)
const GC_STRUCT_NEW = 0x00
const GC_STRUCT_NEW_DEFAULT = 0x01
const GC_STRUCT_GET = 0x02
const GC_STRUCT_GET_S = 0x03
const GC_STRUCT_GET_U = 0x04
const GC_STRUCT_SET = 0x05
const GC_ARRAY_NEW = 0x06
const GC_ARRAY_NEW_DEFAULT = 0x07
const GC_ARRAY_NEW_FIXED = 0x08
const GC_ARRAY_NEW_DATA = 0x09
const GC_ARRAY_NEW_ELEM = 0x0A
const GC_ARRAY_GET = 0x0B
const GC_ARRAY_GET_S = 0x0C
const GC_ARRAY_GET_U = 0x0D
const GC_ARRAY_SET = 0x0E
const GC_ARRAY_LEN = 0x0F
const GC_ARRAY_FILL = 0x10
const GC_ARRAY_COPY = 0x11
const GC_ARRAY_INIT_DATA = 0x12
const GC_ARRAY_INIT_ELEM = 0x13
const GC_REF_TEST = 0x14
const GC_REF_TEST_NULL = 0x15
const GC_REF_CAST = 0x16
const GC_REF_CAST_NULL = 0x17
const GC_BR_ON_CAST = 0x18
const GC_BR_ON_CAST_FAIL = 0x19
const GC_ANY_CONVERT_EXTERN = 0x1A
const GC_EXTERN_CONVERT_ANY = 0x1B
const GC_REF_I31 = 0x1C
const GC_I31_GET_S = 0x1D
const GC_I31_GET_U = 0x1E
