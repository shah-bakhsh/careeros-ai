String? passwordError(String? value,{required bool register}){
  if(value==null||value.isEmpty)return 'Enter your password.';
  if(register&&value.length<8)return 'Use at least 8 characters.';
  return null;
}
String? selectedResume(List<Map<String,dynamic>> resumes,String? selected){
  if(selected!=null&&resumes.any((r)=>r['id']==selected))return selected;
  if(resumes.length==1&&resumes.first['id'] is String)return resumes.first['id'] as String;
  return null;
}
