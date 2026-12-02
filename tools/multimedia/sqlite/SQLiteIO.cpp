#include "chuck_dl.h"
#include <sqlite3.h>
#include <cstdint>
#include <cstring>

namespace {
struct Connection {
    sqlite3 *db=nullptr;
    sqlite3_stmt *stmt=nullptr;
    int stepCode=SQLITE_OK;
    int code=SQLITE_OK;
    void finalize() {
        sqlite3_finalize(stmt);
        stmt=nullptr;
        stepCode=SQLITE_OK;
    }
    ~Connection() { finalize(); sqlite3_close_v2(db); }
    bool column(t_CKINT index) const {
        return stmt && stepCode==SQLITE_ROW && index>=0 && index<sqlite3_column_count(stmt);
    }
    bool parameter(t_CKINT index) const {
        return stmt && stepCode==SQLITE_OK && index>=1 && index<=sqlite3_bind_parameter_count(stmt);
    }
};
t_CKUINT nativeOffset=0;
Connection *state(Chuck_Object *self,CK_DL_API API) {
    return reinterpret_cast<Connection *>(static_cast<uintptr_t>(OBJ_MEMBER_UINT(self,nativeOffset)));
}
bool emptyTail(const char *tail) {
    while(*tail) {
        if(std::strchr(" \t\r\n\f\v;",*tail)) ++tail;
        else if(tail[0]=='-' && tail[1]=='-') {
            while(*tail && *tail!='\n') ++tail;
        } else if(tail[0]=='/' && tail[1]=='*') {
            tail=std::strstr(tail+2,"*/");
            if(!tail) return true;
            tail+=2;
        } else return false;
    }
    return true;
}
}

CK_DLL_CTOR(sql_ctor) {
    OBJ_MEMBER_UINT(SELF,nativeOffset)=0;
    try { OBJ_MEMBER_UINT(SELF,nativeOffset)=reinterpret_cast<uintptr_t>(new Connection); } catch(...) {}
}
CK_DLL_DTOR(sql_dtor) { delete state(SELF,API); }
CK_DLL_MFUN(sql_open) {
    auto *s=state(SELF,API);
    auto *pathValue=GET_NEXT_STRING(ARGS);
    const auto readOnly=GET_NEXT_INT(ARGS);
    RETURN->v_int=0;
    if(!s) return;
    const auto *path=pathValue?API->object->str(pathValue):nullptr;
    if(s->db || !path || !*path || (readOnly!=0 && readOnly!=1)) { s->code=SQLITE_MISUSE; return; }
    sqlite3 *db=nullptr;
    s->code=sqlite3_open_v2(path,&db,readOnly?SQLITE_OPEN_READONLY:SQLITE_OPEN_READWRITE|SQLITE_OPEN_CREATE,nullptr);
    if(s->code==SQLITE_OK) { s->db=db; RETURN->v_int=1; }
    else sqlite3_close_v2(db);
}
CK_DLL_MFUN(sql_close) {
    auto *s=state(SELF,API);
    if(!s) return;
    s->finalize();
    s->code=sqlite3_close_v2(s->db);
    s->db=nullptr;
}
CK_DLL_MFUN(sql_code) {
    auto *s=state(SELF,API);
    RETURN->v_int=s?s->code:SQLITE_MISUSE;
}
CK_DLL_MFUN(sql_error) {
    auto *s=state(SELF,API);
    RETURN->v_string=API->object->create_string(VM,sqlite3_errstr(s?s->code:SQLITE_MISUSE),FALSE);
}
CK_DLL_MFUN(sql_prepare) {
    auto *s=state(SELF,API);
    auto *sqlValue=GET_NEXT_STRING(ARGS);
    RETURN->v_int=0;
    if(!s) return;
    if(!s->db || !sqlValue) { s->code=SQLITE_MISUSE; return; }
    const char *sql=API->object->str(sqlValue);
    sqlite3_stmt *candidate=nullptr;
    const char *tail=nullptr;
    s->code=sqlite3_prepare_v2(s->db,sql,-1,&candidate,&tail);
    if(s->code==SQLITE_OK && candidate && tail && emptyTail(tail)) {
        s->finalize();
        s->stmt=candidate;
        RETURN->v_int=1;
        return;
    } else if(s->code==SQLITE_OK) s->code=SQLITE_MISUSE;
    sqlite3_finalize(candidate);
}
CK_DLL_MFUN(sql_finalize) {
    auto *s=state(SELF,API);
    if(s) s->finalize();
}
CK_DLL_MFUN(sql_reset) {
    auto *s=state(SELF,API);
    RETURN->v_int=0;
    if(!s) return;
    if(!s->stmt) { s->code=SQLITE_MISUSE; return; }
    s->code=sqlite3_reset(s->stmt);
    s->stepCode=SQLITE_OK;
    RETURN->v_int=s->code==SQLITE_OK;
}
CK_DLL_MFUN(sql_step) {
    auto *s=state(SELF,API);
    RETURN->v_int=-1;
    if(!s) return;
    if(!s->stmt) { s->code=SQLITE_MISUSE; return; }
    if(s->stepCode==SQLITE_DONE) { RETURN->v_int=0; return; }
    if(s->stepCode!=SQLITE_OK && s->stepCode!=SQLITE_ROW && s->stepCode!=SQLITE_BUSY) return;
    s->stepCode=sqlite3_step(s->stmt);
    s->code=s->stepCode;
    if(s->stepCode==SQLITE_ROW) RETURN->v_int=1;
    if(s->stepCode==SQLITE_DONE) RETURN->v_int=0;
}
template<typename Binder>
static int bind(Chuck_Object *self,CK_DL_API API,t_CKINT index,Binder binder) {
    auto *s=state(self,API);
    if(!s) return 0;
    s->code=s->parameter(index)?binder(s->stmt,static_cast<int>(index)):SQLITE_MISUSE;
    return s->code==SQLITE_OK;
}
CK_DLL_MFUN(sql_bind_int) {
    const auto index=GET_NEXT_INT(ARGS), value=GET_NEXT_INT(ARGS);
    RETURN->v_int=bind(SELF,API,index,[&](auto *stmt,int i){ return sqlite3_bind_int64(stmt,i,value); });
}
CK_DLL_MFUN(sql_bind_float) {
    const auto index=GET_NEXT_INT(ARGS);
    const auto value=GET_NEXT_FLOAT(ARGS);
    RETURN->v_int=bind(SELF,API,index,[&](auto *stmt,int i){ return sqlite3_bind_double(stmt,i,value); });
}
CK_DLL_MFUN(sql_bind_text) {
    const auto index=GET_NEXT_INT(ARGS);
    auto *value=GET_NEXT_STRING(ARGS);
    RETURN->v_int=bind(SELF,API,index,[&](auto *stmt,int i){
        return value?sqlite3_bind_text(stmt,i,API->object->str(value),-1,SQLITE_TRANSIENT):SQLITE_MISUSE;
    });
}
CK_DLL_MFUN(sql_bind_null) {
    const auto index=GET_NEXT_INT(ARGS);
    RETURN->v_int=bind(SELF,API,index,sqlite3_bind_null);
}
CK_DLL_MFUN(sql_columns) {
    auto *s=state(SELF,API);
    RETURN->v_int=s && s->stmt?sqlite3_column_count(s->stmt):-1;
}
CK_DLL_MFUN(sql_column_type) {
    auto *s=state(SELF,API);
    const auto index=GET_NEXT_INT(ARGS);
    RETURN->v_int=s && s->column(index)?sqlite3_column_type(s->stmt,index):0;
}
CK_DLL_MFUN(sql_column_int) {
    auto *s=state(SELF,API);
    const auto index=GET_NEXT_INT(ARGS);
    RETURN->v_int=s && s->column(index)?sqlite3_column_int64(s->stmt,index):0;
}
CK_DLL_MFUN(sql_column_float) {
    auto *s=state(SELF,API);
    const auto index=GET_NEXT_INT(ARGS);
    RETURN->v_float=s && s->column(index)?sqlite3_column_double(s->stmt,index):0;
}
CK_DLL_MFUN(sql_column_text) {
    auto *s=state(SELF,API);
    const auto index=GET_NEXT_INT(ARGS);
    const auto *value=s && s->column(index)?sqlite3_column_text(s->stmt,index):nullptr;
    RETURN->v_string=API->object->create_string(VM,value?reinterpret_cast<const char *>(value):"",FALSE);
}
CK_DLL_QUERY(SQLiteIO) {
    QUERY->setname(QUERY,"SQLiteIO");
    QUERY->begin_class(QUERY,"SQLiteIO","Object");
    nativeOffset=QUERY->add_mvar(QUERY,"int","@sqliteNative",FALSE);
    if(nativeOffset==CK_INVALID_OFFSET) return FALSE;
    QUERY->add_ctor(QUERY,sql_ctor);
    QUERY->add_dtor(QUERY,sql_dtor);
    QUERY->add_mfun(QUERY,sql_open,"int","open");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_arg(QUERY,"int","readOnly");
    QUERY->add_mfun(QUERY,sql_close,"void","close");
    QUERY->add_mfun(QUERY,sql_code,"int","code");
    QUERY->add_mfun(QUERY,sql_error,"string","error");
    QUERY->add_mfun(QUERY,sql_prepare,"int","prepare");
    QUERY->add_arg(QUERY,"string","sql");
    QUERY->add_mfun(QUERY,sql_finalize,"void","finalize");
    QUERY->add_mfun(QUERY,sql_reset,"int","reset");
    QUERY->add_mfun(QUERY,sql_step,"int","step");
    QUERY->add_mfun(QUERY,sql_bind_int,"int","bindInt");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,sql_bind_float,"int","bindFloat");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,sql_bind_text,"int","bindText");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"string","value");
    QUERY->add_mfun(QUERY,sql_bind_null,"int","bindNull");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,sql_columns,"int","columnCount");
    QUERY->add_mfun(QUERY,sql_column_type,"int","columnType");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,sql_column_int,"int","columnInt");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,sql_column_float,"float","columnFloat");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,sql_column_text,"string","columnText");
    QUERY->add_arg(QUERY,"int","index");
    return QUERY->end_class(QUERY);
}
