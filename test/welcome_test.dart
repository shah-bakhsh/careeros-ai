import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:careeros_ai/welcome.dart';

void main(){
  testWidgets('Welcome page uses explicit candidate, employer and sign-in callbacks',(tester)async{
    String? selected;
    await tester.pumpWidget(MaterialApp(home:WelcomePage(onCandidate:()=>selected='candidate',onEmployer:()=>selected='employer',onSignIn:()=>selected='login')));
    expect(find.byType(TextFormField),findsNothing);
    await tester.ensureVisible(find.byKey(const Key('welcome-candidate')));
    await tester.tap(find.byKey(const Key('welcome-candidate')));
    expect(selected,'candidate');
    await tester.ensureVisible(find.text('For employers'));
    await tester.tap(find.text('For employers'));
    expect(selected,'employer');
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    expect(selected,'login');
    expect(tester.takeException(),isNull);
  });
  testWidgets('Welcome page fits a narrow phone',(tester)async{
    tester.view.physicalSize=const Size(360,800);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home:WelcomePage(onCandidate:(){},onEmployer:(){},onSignIn:(){})));
    expect(find.text('CareerOS AI'),findsWidgets);
    expect(tester.takeException(),isNull);
  });
}
