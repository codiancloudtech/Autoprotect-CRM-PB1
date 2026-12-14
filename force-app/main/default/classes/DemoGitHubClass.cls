/**
 * @description Demo Apex class created to demonstrate Git version control
 *              and Salesforce source code management using GitHub.
 *
 * This class provides basic utility methods for returning a welcome
 * message and performing addition of two integer values.
 *
 * @author AutoProtect CRM Development Team
 * @date 14-Dec-2026
 */
public with sharing class DemoGitHubClass {

    public static String getMessage() {
        return 'Hello from AutoProtect CRM!';
    }

    public static Integer addNumbers(Integer num1, Integer num2) {
        return num1 + num2;
    }
}
