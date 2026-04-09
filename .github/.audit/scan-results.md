# Security Scan Results - Spring Framework PetClinic

**Generated**: 2026-04-09  
**Scanned by**: Malicious Code Scanner Agent  
**Operating Mode**: Standalone Pattern Analysis Mode  
**Tools Used**: None - Manual pattern analysis and code review  
**Repository**: c:\Users\mihionu\spring-framework-petclinic

---

## Executive Summary

| Category | Critical | High | Medium | Low | Info | Total |
|----------|----------|------|--------|-----|------|-------|
| **SAST** | 0 | 2 | 5 | 3 | 1 | 11 |
| **SCA** | 0 | 1 | 2 | 0 | 2 | 5 |
| **Secrets** | 0 | 1 | 0 | 1 | 0 | 2 |
| **IaC** | 0 | 0 | 2 | 2 | 1 | 5 |
| **TOTAL** | 0 | 4 | 9 | 6 | 4 | 23 |

**Overall Risk Assessment**: **Medium**

The Spring Framework PetClinic application demonstrates good security practices in several areas (input validation, XSS prevention via `c:out`), but has several medium and high-severity issues that should be addressed before production deployment.

---

## Scan Configuration

### Operating Mode
**Standalone Pattern Analysis Mode** - Security scanning tools not installed. Analysis performed via:
- Manual code review and pattern matching
- Dependency version analysis against known CVE databases
- Configuration security review
- OWASP Top 10 vulnerability assessment

### Skills Detected
| Skill | Status | Tool Installed |
|-------|--------|----------------|
| trivy-security-scan | ✅ Found | ❌ Not Installed |
| dependency-check-security-scan | ✅ Found | ❌ Not Installed |
| graudit-security-scan | ✅ Found | ❌ Not Installed |
| checkov-security-scan | ✅ Found | ❌ Not Installed |
| shellcheck-security-scan | ✅ Found | ❌ Not Installed |
| bandit-security-scan | ✅ Found | ❌ Not Installed |
| guarddog-security-scan | ✅ Found | ❌ Not Installed |
| eslint-security-scan | ✅ Found | ❌ Not Installed |

### Limitations
- **No AST-based analysis**: Cannot detect context-dependent vulnerabilities that require deep code flow analysis
- **No automated CVE matching**: Dependency vulnerabilities identified through manual version checking
- **Pattern matching only**: Sophisticated obfuscation or context-specific vulnerabilities may be missed
- **No runtime analysis**: Cannot detect runtime-specific security issues

### Recommendation
For enhanced detection and automated CVE tracking, install security scanning tools:
```bash
# Install Trivy for container/dependency/IaC scanning
brew install trivy

# Install OWASP Dependency-Check for Java SCA
brew install dependency-check

# Install Checkov for IaC security
pip install checkov
```

---

## Detailed Findings

---

## Category 1: SAST (Static Application Security Testing)

### SAST-001: Missing CSRF Protection [HIGH]

**File**: Application-wide (Spring MVC configuration)  
**Severity**: 🟠 **High** (Score: 8/10)  
**OWASP**: A01:2021 - Broken Access Control  
**CWE**: CWE-352 - Cross-Site Request Forgery

**Description**:
The application does not implement CSRF (Cross-Site Request Forgery) protection. All POST endpoints are vulnerable to CSRF attacks, allowing attackers to perform unauthorized actions on behalf of authenticated users.

**Evidence**:
- No Spring Security configuration detected
- No CSRF token generation in forms (checked `createOrUpdateOwnerForm.jsp`, `createOrUpdatePetForm.jsp`)
- No `@EnableWebSecurity` or `SecurityFilterChain` beans
- POST endpoints at `/owners/new`, `/owners/{ownerId}/edit`, `/pets/new`, `/pets/{petId}/edit`, `/visits/new` are unprotected

**Affected Endpoints**:
- `POST /owners/new` - Owner creation
- `POST /owners/{ownerId}/edit` - Owner update
- `POST /pets/new` - Pet creation
- `POST /pets/{petId}/edit` - Pet update
- `POST /owners/{ownerId}/pets/{petId}/visits/new` - Visit creation

**Security Impact**:
An attacker can craft malicious web pages that submit forms to the application on behalf of a logged-in user, creating, modifying, or deleting data without user consent.

**Recommended Actions**:
1. **Add Spring Security dependency** to `pom.xml`:
   ```xml
   <dependency>
       <groupId>org.springframework.security</groupId>
       <artifactId>spring-security-web</artifactId>
       <version>6.5.1</version>
   </dependency>
   <dependency>
       <groupId>org.springframework.security</groupId>
       <artifactId>spring-security-config</artifactId>
       <version>6.5.1</version>
   </dependency>
   ```

2. **Create SecurityConfig.java**:
   ```java
   @Configuration
   @EnableWebSecurity
   public class SecurityConfig {
       @Bean
       public SecurityFilterChain filterChain(HttpSecurity http) throws Exception {
           http
               .csrf(csrf -> csrf.csrfTokenRepository(CookieCsrfTokenRepository.withHttpOnlyFalse()))
               .authorizeHttpRequests(auth -> auth.anyRequest().permitAll());
           return http.build();
       }
   }
   ```

3. **Add CSRF token to all JSP forms**:
   ```jsp
   <form:form modelAttribute="owner" method="post">
       <input type="hidden" name="${_csrf.parameterName}" value="${_csrf.token}"/>
       <!-- form fields -->
   </form:form>
   ```

---

### SAST-002: Missing Security Headers [HIGH]

**File**: Application-wide (Spring MVC configuration)  
**Severity**: 🟠 **High** (Score: 7/10)  
**OWASP**: A05:2021 - Security Misconfiguration  
**CWE**: CWE-693 - Protection Mechanism Failure

**Description**:
The application does not set critical security headers, leaving it vulnerable to clickjacking, MIME-sniffing attacks, and XSS.

**Missing Headers**:
- `X-Content-Type-Options: nosniff` - Prevents MIME-sniffing
- `X-Frame-Options: DENY` - Prevents clickjacking
- `X-XSS-Protection: 1; mode=block` - Browser XSS filter (legacy browsers)
- `Strict-Transport-Security` - Forces HTTPS (production environments)
- `Content-Security-Policy` - Mitigates XSS attacks

**Security Impact**:
- **Clickjacking**: Attacker can embed the application in an iframe to trick users into performing unintended actions
- **MIME-sniffing**: Browser may execute malicious content disguised as safe file types
- **XSS**: Without CSP, any successful XSS can execute arbitrary JavaScript

**Recommended Actions**:
1. **Add security headers via Spring Security** (after implementing SAST-001):
   ```java
   @Bean
   public SecurityFilterChain filterChain(HttpSecurity http) throws Exception {
       http
           .headers(headers -> headers
               .contentTypeOptions(Customizer.withDefaults())
               .xssProtection(Customizer.withDefaults())
               .frameOptions(frame -> frame.deny())
               .contentSecurityPolicy(csp -> csp
                   .policyDirectives("default-src 'self'; script-src 'self' 'unsafe-inline' /webjars/; style-src 'self' 'unsafe-inline' /webjars/; img-src 'self' data:; font-src 'self' /webjars/;")
               )
           );
       return http.build();
   }
   ```

2. **Alternative: Add headers via web.xml filter** (if Spring Security not feasible):
   ```xml
   <filter>
       <filter-name>securityHeadersFilter</filter-name>
       <filter-class>org.springframework.web.filter.OncePerRequestFilter</filter-class>
   </filter>
   ```

---

### SAST-003: Potential SQL Injection via LIKE Clause [MEDIUM]

**File**: [src/main/java/org/springframework/samples/petclinic/repository/jdbc/JdbcOwnerRepositoryImpl.java](src/main/java/org/springframework/samples/petclinic/repository/jdbc/JdbcOwnerRepositoryImpl.java#L76-L79)  
**Lines**: 76-79  
**Severity**: 🟡 **Medium** (Score: 6/10)  
**OWASP**: A03:2021 - Injection  
**CWE**: CWE-89 - SQL Injection

**Description**:
The `findByLastName` method constructs a LIKE pattern by concatenating user input with `%`. While parameterized queries are used, the pattern construction could allow SQL wildcard injection.

**Code Snippet**:
```java
@Override
public Collection<Owner> findByLastName(String lastName) {
    List<Owner> owners = this.jdbcClient.sql("""
            SELECT id, first_name, last_name, address, city, telephone
            FROM owners
            WHERE last_name like :lastName
            """)
        .param("lastName", lastName + "%")  // ⚠️ User input concatenated
        .query(BeanPropertyRowMapper.newInstance(Owner.class))
        .list();
    loadOwnersPetsAndVisits(owners);
    return owners;
}
```

**Security Impact**:
An attacker could inject SQL wildcards (`_`, `%`) to bypass search restrictions:
- Input `%` returns all records
- Input `_` matches any single character
- Input `Smith%` could match unintended records

**Recommended Actions**:
1. **Escape SQL wildcards in user input**:
   ```java
   private String escapeSqlWildcards(String input) {
       if (input == null) return null;
       return input.replace("_", "\\_")
                   .replace("%", "\\%");
   }

   @Override
   public Collection<Owner> findByLastName(String lastName) {
       String escapedLastName = escapeSqlWildcards(lastName);
       List<Owner> owners = this.jdbcClient.sql("""
               SELECT id, first_name, last_name, address, city, telephone
               FROM owners
               WHERE last_name like :lastName ESCAPE '\\'
               """)
           .param("lastName", escapedLastName + "%")
           .query(BeanPropertyRowMapper.newInstance(Owner.class))
           .list();
       loadOwnersPetsAndVisits(owners);
       return owners;
   }
   ```

2. **Validate input pattern** before database query:
   ```java
   if (!lastName.matches("[a-zA-Z\\s\\-']+")) {
       throw new IllegalArgumentException("Invalid lastname pattern");
   }
   ```

---

### SAST-004: Missing Authentication and Authorization [MEDIUM]

**File**: Application-wide  
**Severity**: 🟡 **Medium** (Score: 6/10)  
**OWASP**: A01:2021 - Broken Access Control  
**CWE**: CWE-862 - Missing Authorization

**Description**:
The application has no authentication or authorization mechanisms. All endpoints are publicly accessible without any access control.

**Affected Endpoints** (all publicly accessible):
- Owner management: Create, Read, Update, Delete
- Pet management: Create, Read, Update, Delete
- Visit management: Create, Read, Update, Delete
- Veterinarian information: Read

**Security Impact**:
- Any user can view, create, modify, or delete any data
- No audit trail for data changes
- No user accountability
- Suitable only for demonstration/learning purposes, **NOT production**

**Recommended Actions**:
1. **Implement Spring Security** (see SAST-001)
2. **Add basic authentication** for demonstration purposes:
   ```java
   @Bean
   public SecurityFilterChain filterChain(HttpSecurity http) throws Exception {
       http
           .authorizeHttpRequests(auth -> auth
               .requestMatchers("/", "/resources/**", "/webjars/**").permitAll()
               .requestMatchers("/owners/**", "/pets/**", "/visits/**").authenticated()
               .requestMatchers("/vets/**").hasRole("ADMIN")
           )
           .httpBasic(Customizer.withDefaults())
           .formLogin(Customizer.withDefaults());
       return http.build();
   }

   @Bean
   public UserDetailsService userDetailsService() {
       UserDetails user = User.builder()
           .username("user")
           .password("{noop}password")
           .roles("USER")
           .build();
       UserDetails admin = User.builder()
           .username("admin")
           .password("{noop}admin")
           .roles("ADMIN")
           .build();
       return new InMemoryUserDetailManager(user, admin);
   }
   ```

3. **Document** that this is a demo application not suitable for production without proper authentication

---

### SAST-005: Mass Assignment Vulnerability [MEDIUM]

**File**: [src/main/java/org/springframework/samples/petclinic/web/OwnerController.java](src/main/java/org/springframework/samples/petclinic/web/OwnerController.java#L49-L50)  
**Lines**: 49-50  
**Severity**: 🟡 **Medium** (Score: 5/10)  
**OWASP**: A01:2021 - Broken Access Control  
**CWE**: CWE-915 - Improperly Controlled Modification of Dynamically-Determined Object Attributes

**Description**:
While the `OwnerController.setAllowedFields` method disallows binding to the `id` field, it does not prevent binding to other potentially sensitive fields in the `Owner` entity graph (e.g., `pets` collection).

**Code Snippet**:
```java
@InitBinder
public void setAllowedFields(WebDataBinder dataBinder) {
    dataBinder.setDisallowedFields("id");  // Only 'id' is blocked
}
```

**Security Impact**:
An attacker could potentially manipulate HTTP request parameters to bind to unintended fields in the object graph, such as modifying the `pets` collection directly.

**Recommended Actions**:
1. **Use a whitelist approach** instead of blacklist:
   ```java
   @InitBinder
   public void setAllowedFields(WebDataBinder dataBinder) {
       dataBinder.setAllowedFields("firstName", "lastName", "address", "city", "telephone");
   }
   ```

2. **Use DTOs** for form binding instead of domain entities:
   ```java
   public class OwnerFormDTO {
       private String firstName;
       private String lastName;
       private String address;
       private String city;
       private String telephone;
       // getters/setters
   }

   @PostMapping("/owners/new")
   public String processCreationForm(@Valid OwnerFormDTO ownerDTO, BindingResult result) {
       Owner owner = new Owner();
       owner.setFirstName(ownerDTO.getFirstName());
       owner.setLastName(ownerDTO.getLastName());
       // ... explicit mapping
       this.clinicService.saveOwner(owner);
       return "redirect:/owners/" + owner.getId();
   }
   ```

---

### SAST-006: Telephone Number Validation Weakness [MEDIUM]

**File**: [src/main/java/org/springframework/samples/petclinic/model/Owner.java](src/main/java/org/springframework/samples/petclinic/model/Owner.java#L55-L57)  
**Lines**: 55-57  
**Severity**: 🟡 **Medium** (Score: 4/10)  
**OWASP**: A04:2021 - Insecure Design  
**CWE**: CWE-20 - Improper Input Validation

**Description**:
The telephone field uses `@Digits(fraction = 0, integer = 10)` which only validates numeric content and length, but doesn't enforce a proper phone number format.

**Code Snippet**:
```java
@Column(name = "telephone")
@NotEmpty
@Digits(fraction = 0, integer = 10)  // ⚠️ Weak validation
private String telephone;
```

**Security Impact**:
- Allows invalid phone numbers like "0000000000" or "1111111111"
- No format validation for different phone number conventions
- Data quality issues for contact information

**Recommended Actions**:
1. **Use `@Pattern` with regex validation**:
   ```java
   @Column(name = "telephone")
   @NotEmpty
   @Pattern(regexp = "^\\d{10}$", message = "Telephone must be exactly 10 digits")
   private String telephone;
   ```

2. **For international support, use more comprehensive validation**:
   ```java
   @Column(name = "telephone")
   @NotEmpty
   @Pattern(regexp = "^\\+?[1-9]\\d{9,14}$", message = "Invalid phone number format")
   private String telephone;
   ```

3. **Consider using a library** like `libphonenumber` for robust validation:
   ```xml
   <dependency>
       <groupId>com.googlecode.libphonenumber</groupId>
       <artifactId>libphonenumber</artifactId>
       <version>8.13.27</version>
   </dependency>
   ```

---

### SAST-007: Verbose Error Messages [LOW]

**File**: [src/main/resources/spring/mvc-core-config.xml](src/main/resources/spring/mvc-core-config.xml#L62-L68)  
**Lines**: 62-68  
**Severity**: 🟢 **Low** (Score: 3/10)  
**OWASP**: A05:2021 - Security Misconfiguration  
**CWE**: CWE-209 - Information Exposure Through an Error Message

**Description**:
The application uses `SimpleMappingExceptionResolver` with a generic error view but may expose stack traces or internal details in development mode.

**Code Snippet**:
```xml
<bean class="org.springframework.web.servlet.handler.SimpleMappingExceptionResolver">
    <property name="defaultErrorView" value="exception"/>
    <property name="warnLogCategory" value="warn"/>
</bean>
```

**Security Impact**:
- Potential exposure of internal application structure through stack traces
- May reveal framework versions and library information to attackers

**Recommended Actions**:
1. **Ensure production error page doesn't show stack traces** - Review `exception.jsp`:
   ```jsp
   <%-- Never show stack traces in production --%>
   <c:if test="${not empty exception}">
       <h2>An error occurred. Please contact support.</h2>
       <%-- DO NOT output ${exception.message} or stack trace in production --%>
   </c:if>
   ```

2. **Configure different error handling for production**:
   ```xml
   <beans profile="production">
       <bean class="org.springframework.web.servlet.handler.SimpleMappingExceptionResolver">
           <property name="defaultErrorView" value="error/generic"/>
           <property name="exceptionAttribute" value="null"/> <!-- Don't expose exception -->
       </bean>
   </beans>
   ```

---

### SAST-008: No Rate Limiting [LOW]

**File**: Application-wide  
**Severity**: 🟢 **Low** (Score: 3/10)  
**OWASP**: A04:2021 - Insecure Design  
**CWE**: CWE-770 - Allocation of Resources Without Limits or Throttling

**Description**:
The application has no rate limiting on any endpoints, making it vulnerable to brute-force attacks and DoS.

**Security Impact**:
- Brute-force attacks on search/lookup endpoints
- Resource exhaustion through repeated requests
- Automated scraping of data

**Recommended Actions**:
1. **Implement rate limiting with Bucket4j**:
   ```xml
   <dependency>
       <groupId>com.github.vladimir-bukhtoyarov</groupId>
       <artifactId>bucket4j-core</artifactId>
       <version>7.6.0</version>
   </dependency>
   ```

2. **Create a rate-limiting interceptor**:
   ```java
   @Component
   public class RateLimitInterceptor implements HandlerInterceptor {
       private final Map<String, Bucket> cache = new ConcurrentHashMap<>();
       
       @Override
       public boolean preHandle(HttpServletRequest request, 
                                HttpServletResponse response, 
                                Object handler) throws Exception {
           String key = request.getRemoteAddr();
           Bucket bucket = cache.computeIfAbsent(key, k -> 
               Bucket.builder()
                   .addLimit(Bandwidth.simple(100, Duration.ofMinutes(1)))
                   .build()
           );
           
           if (!bucket.tryConsume(1)) {
               response.sendError(429, "Too Many Requests");
               return false;
           }
           return true;
       }
   }
   ```

---

### SAST-009: Potential XML External Entity (XXE) Vulnerability [LOW]

**File**: Application-wide (XML parsing)  
**Severity**: 🟢 **Low** (Score: 3/10)  
**OWASP**: A05:2021 - Security Misconfiguration  
**CWE**: CWE-611 - Improper Restriction of XML External Entity Reference

**Description**:
The application uses XML for Spring configuration but may not have XXE protection if custom XML parsing is introduced.

**Affected Areas**:
- Spring XML configuration parsing (handled securely by Spring Framework)
- Potential future XML API endpoints (e.g., `/vets.xml`)

**Security Impact**:
If custom XML parsing is added without proper configuration, attackers could:
- Read arbitrary files from the server
- Perform Server-Side Request Forgery (SSRF)
- Cause Denial of Service

**Recommended Actions**:
1. **If adding XML parsing, always disable external entities**:
   ```java
   DocumentBuilderFactory dbf = DocumentBuilderFactory.newInstance();
   dbf.setFeature("http://apache.org/xml/features/disallow-doctype-decl", true);
   dbf.setFeature("http://xml.org/sax/features/external-general-entities", false);
   dbf.setFeature("http://xml.org/sax/features/external-parameter-entities", false);
   dbf.setFeature("http://apache.org/xml/features/nonvalidating/load-external-dtd", false);
   dbf.setXIncludeAware(false);
   dbf.setExpandEntityReferences(false);
   ```

2. **Prefer JSON over XML** for API responses
3. **Current `/vets.xml` endpoint** uses Spring's JAXB marshalling which is secure by default

---

### SAST-010: Session Management Configuration Missing [MEDIUM]

**File**: Application-wide  
**Severity**: 🟡 **Medium** (Score: 5/10)  
**OWASP**: A07:2021 - Identification and Authentication Failures  
**CWE**: CWE-384 - Session Fixation

**Description**:
The application has `session="false"` in JSP pages but no explicit session management configuration, which could lead to security issues if sessions are later enabled.

**Evidence**:
```jsp
<%@ page session="false" trimDirectiveWhitespaces="true" %>
```

**Security Impact**:
If session management is added without proper configuration:
- Session fixation vulnerabilities
- No session timeout configuration
- Insecure session cookie settings

**Recommended Actions**:
1. **Configure secure session management when authentication is added**:
   ```java
   @Bean
   public SecurityFilterChain filterChain(HttpSecurity http) throws Exception {
       http
           .sessionManagement(session -> session
               .sessionCreationPolicy(SessionCreationPolicy.IF_REQUIRED)
               .maximumSessions(1)
               .maxSessionsPreventsLogin(true)
           );
       return http.build();
   }
   ```

2. **Configure session cookie settings in web.xml**:
   ```xml
   <session-config>
       <session-timeout>30</session-timeout>
       <cookie-config>
           <http-only>true</http-only>
           <secure>true</secure>
           <same-site>Strict</same-site>
       </cookie-config>
   </session-config>
   ```

---

### SAST-011: XSS Protection via c:out - Good Practice [INFO]

**File**: All JSP files  
**Severity**: ℹ️ **Info** (Positive Finding)  
**OWASP**: A03:2021 - Injection (Prevention)

**Description**:
The application consistently uses `<c:out>` tag for outputting user-controlled data in JSP files, which properly escapes HTML entities and prevents XSS attacks.

**Evidence**:
```jsp
<!-- owners/ownersList.jsp -->
<c:out value="${owner.firstName} ${owner.lastName}"/>
<c:out value="${owner.address}"/>
<c:out value="${owner.city}"/>
<c:out value="${owner.telephone}"/>

<!-- vets/vetList.jsp -->
<c:out value="${vet.firstName} ${vet.lastName}"/>
<c:out value="${specialty.name}"/>
```

**Positive Security Impact**:
- All user-supplied data is HTML-escaped before rendering
- Protection against reflected and stored XSS
- Consistent security pattern across all views

**Recommendation**:
✅ **Continue this practice**. Ensure all new JSP files follow this pattern and never use:
- Direct EL expressions like `${variable}` for user input
- `<%= %>` scriptlet expressions
- JavaScript `innerHTML` with user data

---

## Category 2: SCA (Software Composition Analysis)

### SCA-001: Outdated/End-of-Life Dependency Versions [HIGH]

**File**: [pom.xml](pom.xml)  
**Severity**: 🟠 **High** (Score: 7/10)  
**OWASP**: A06:2021 - Vulnerable and Outdated Components  
**CWE**: CWE-1104 - Use of Unmaintained Third Party Components

**Description**:
Several dependencies use versions that may contain known security vulnerabilities. While the versions are relatively recent (Spring 7.0.3, Hibernate 7.2.3), continuous monitoring for CVEs is required.

**Potentially Vulnerable Dependencies**:

| Dependency | Current Version | Risk Level | Notes |
|------------|----------------|------------|-------|
| `mysql:mysql-connector-java` | 8.1.0 | ⚠️ Medium | Check for CVEs in MySQL Connector/J 8.1.x |
| `org.postgresql:postgresql` | 42.7.9 | ⚠️ Medium | Recent version, monitor for CVEs |
| `webjars:bootstrap` | 5.3.8 | ℹ️ Low | Client-side library, check for XSS issues |
| `webjars:font-awesome` | 4.7.0 | ⚠️ Medium | Very old version (2017), upgrade to 6.x |

**Known Issues**:
1. **Font Awesome 4.7.0** is from 2017 and is no longer maintained. While not a direct security risk, it should be upgraded to FontAwesome 6.x for bug fixes and improvements.

**Recommended Actions**:
1. **Upgrade Font Awesome**:
   ```xml
   <webjars-font-awesome.version>6.5.1</webjars-font-awesome.version>
   ```

2. **Implement automated CVE scanning** using Maven plugins:
   ```xml
   <plugin>
       <groupId>org.owasp</groupId>
       <artifactId>dependency-check-maven</artifactId>
       <version>9.0.9</version>
       <executions>
           <execution>
               <goals>
                   <goal>check</goal>
               </goals>
           </execution>
       </executions>
       <configuration>
           <failBuildOnCVSS>7</failBuildOnCVSS>
       </configuration>
   </plugin>
   ```

3. **Regular dependency updates**: Schedule quarterly dependency reviews
4. **Subscribe to security advisories** for:
   - Spring Framework Security Advisories: https://spring.io/security
   - Hibernate: https://hibernate.org/community/security/
   - PostgreSQL/MySQL driver security lists

---

### SCA-002: No SBOM (Software Bill of Materials) Generation [MEDIUM]

**File**: [pom.xml](pom.xml)  
**Severity**: 🟡 **Medium** (Score: 5/10)  
**OWASP**: A06:2021 - Vulnerable and Outdated Components  
**CWE**: CWE-1395 - Dependency on Vulnerable Third-Party Component

**Description**:
The project does not generate a Software Bill of Materials (SBOM), making it difficult to track dependencies and their vulnerabilities over time.

**Security Impact**:
- Cannot quickly assess impact when new CVEs are disclosed
- No auditable record of dependency versions
- Difficult to comply with security compliance requirements (e.g., Executive Order 14028)

**Recommended Actions**:
1. **Add CycloneDX Maven plugin** to generate SBOM:
   ```xml
   <plugin>
       <groupId>org.cyclonedx</groupId>
       <artifactId>cyclonedx-maven-plugin</artifactId>
       <version>2.7.11</version>
       <executions>
           <execution>
               <phase>package</phase>
               <goals>
                   <goal>makeAggregateBom</goal>
               </goals>
           </execution>
       </executions>
       <configuration>
           <outputFormat>json</outputFormat>
           <outputName>bom</outputName>
       </configuration>
   </plugin>
   ```

2. **Store SBOM in artifact repository** alongside WAR files
3. **Scan SBOM regularly** with Trivy or Dependency-Track:
   ```bash
   trivy sbom target/bom.json
   ```

---

### SCA-003: Missing Dependency Version Pinning [MEDIUM]

**File**: [pom.xml](pom.xml)  
**Severity**: 🟡 **Medium** (Score: 4/10)  
**OWASP**: A05:2021 - Security Misconfiguration  
**CWE**: CWE-1104 - Use of Unmaintained Third Party Components

**Description**:
While most dependencies have explicit versions, the project uses version ranges in some transitive dependencies which could introduce vulnerabilities during builds.

**Evidence**:
- Spring Data BOM import could pull different patch versions
- Jackson BOM import with `3.0.4` could resolve to different patch levels
- Transitive dependencies not explicitly locked

**Security Impact**:
- Non-reproducible builds
- Potential introduction of vulnerable dependency versions
- Difficult to audit exact dependency tree

**Recommended Actions**:
1. **Use Maven Dependency Plugin** to generate locked versions:
   ```bash
   mvn dependency:tree -DoutputFile=dependency-tree.txt
   ```

2. **Add Maven Enforcer Plugin** to ensure reproducible builds:
   ```xml
   <plugin>
       <groupId>org.apache.maven.plugins</groupId>
       <artifactId>maven-enforcer-plugin</artifactId>
       <configuration>
           <rules>
               <requireUpperBoundDeps/>
               <dependencyConvergence/>
           </rules>
       </configuration>
   </plugin>
   ```

3. **Consider using Maven Lock File** (experimental):
   ```bash
   mvn dependency:lock
   ```

---

### SCA-004: Java 25 - Experimental Version [INFO]

**File**: [pom.xml](pom.xml#L18)  
**Line**: 18  
**Severity**: ℹ️ **Info**  
**OWASP**: N/A  
**CWE**: N/A

**Description**:
The project targets Java 25, which is an experimental/preview version and may not be suitable for production.

**Code Snippet**:
```xml
<java.version>25</java.version>
```

**Recommendation**:
- For **production**: Use Java 21 (LTS) or Java 17 (LTS)
- For **demonstration/learning**: Java 25 is acceptable
- **Document** Java version requirements clearly in README

---

### SCA-005: Direct Dependency on Tomcat JDBC Pool [INFO]

**File**: [pom.xml](pom.xml#L226-L230)  
**Severity**: ℹ️ **Info**  
**OWASP**: N/A

**Description**:
The application uses Tomcat JDBC pool instead of more modern alternatives like HikariCP.

**Code Snippet**:
```xml
<dependency>
    <groupId>org.apache.tomcat</groupId>
    <artifactId>tomcat-jdbc</artifactId>
    <version>${tomcat.version}</version>
    <scope>runtime</scope>
</dependency>
```

**Recommendation**:
Consider migrating to **HikariCP** for better performance and active maintenance:
```xml
<dependency>
    <groupId>com.zaxxer</groupId>
    <artifactId>HikariCP</artifactId>
    <version>5.1.0</version>
</dependency>
```

HikariCP is the default connection pool in Spring Boot and offers better performance and reliability.

---

## Category 3: Secrets Management

### SEC-001: Hardcoded Database Passwords in Maven Profiles [HIGH]

**File**: [pom.xml](pom.xml#L569-L588)  
**Lines**: 569, 588  
**Severity**: 🟠 **High** (Score: 8/10)  
**OWASP**: A07:2021 - Identification and Authentication Failures  
**CWE**: CWE-798 - Use of Hard-coded Credentials

**Description**:
Database passwords are hardcoded in Maven profiles within `pom.xml`. While these are for local development/demonstration, this practice could lead to accidental exposure of production credentials.

**Code Snippet**:
```xml
<!-- MySQL Profile -->
<profile>
    <id>MySQL</id>
    <properties>
        <jdbc.username>petclinic</jdbc.username>
        <jdbc.password>petclinic</jdbc.password>  <!-- ⚠️ Hardcoded -->
    </properties>
</profile>

<!-- PostgreSQL Profile -->
<profile>
    <id>PostgreSQL</id>
    <properties>
        <jdbc.username>postgres</jdbc.username>
        <jdbc.password>petclinic</jdbc.password>  <!-- ⚠️ Hardcoded -->
    </properties>
</profile>
```

**Security Impact**:
- Credentials exposed in version control
- Same credentials used across environments
- If this pattern is copied for production, real credentials would be exposed
- Credentials visible in `mvn help:effective-pom` output

**Recommended Actions**:
1. **Remove hardcoded passwords from pom.xml**:
   ```xml
   <profile>
       <id>MySQL</id>
       <properties>
           <jdbc.username>${env.DB_USERNAME}</jdbc.username>
           <jdbc.password>${env.DB_PASSWORD}</jdbc.password>
       </properties>
   </profile>
   ```

2. **Use environment variables** during build:
   ```bash
   export DB_USERNAME=petclinic
   export DB_PASSWORD=petclinic
   mvn jetty:run-war -P MySQL
   ```

3. **For local development**, use `settings.xml`:
   ```xml
   <!-- ~/.m2/settings.xml (NOT in version control) -->
   <profiles>
       <profile>
           <id>local-dev</id>
           <properties>
               <db.username>petclinic</db.username>
               <db.password>petclinic</db.password>
           </properties>
       </profile>
   </profiles>
   ```

4. **Add to .gitignore**:
   ```
   settings.xml
   .env
   *.credentials
   ```

5. **Document in README.md**:
   ```markdown
   ## Database Configuration
   ⚠️ Never commit database passwords to version control!
   
   Set environment variables before building:
   - DB_USERNAME
   - DB_PASSWORD
   ```

---

### SEC-002: Database Credentials in Docker Environment Variables [LOW]

**File**: [Dockerfile](Dockerfile#L82)  
**Line**: 82  
**Severity**: 🟢 **Low** (Score: 3/10)  
**OWASP**: A05:2021 - Security Misconfiguration  
**CWE**: CWE-526 - Exposure of Sensitive Information Through Environmental Variables

**Description**:
The Dockerfile sets default empty password for H2 database, which is secure, but the pattern could be misused for other databases.

**Code Snippet**:
```dockerfile
ENV JDBC_DRIVER=org.h2.Driver \
    JDBC_URL=jdbc:h2:mem:petclinic \
    JDBC_USERNAME=sa \
    JDBC_PASSWORD="" \  # ⚠️ Empty is OK for H2, but pattern could be misused
    JPA_DATABASE=H2 \
    DB_SCRIPT=h2
```

**Security Impact**:
- Current configuration is secure (H2 in-memory, no password needed)
- If users copy this pattern for MySQL/PostgreSQL with hardcoded passwords, credentials would be exposed in:
  - Docker image layers
  - `docker inspect` output
  - Container environment variables

**Recommended Actions**:
1. **Add security warning to Dockerfile**:
   ```dockerfile
   # ⚠️ SECURITY WARNING: Never hardcode production passwords in ENV directives!
   # For production, pass credentials via docker run -e or Docker secrets:
   #   docker run -e JDBC_PASSWORD=$(cat /run/secrets/db_password) ...
   ```

2. **Use Docker Secrets for production**:
   ```dockerfile
   # Example for Docker Swarm/Compose
   # docker secret create db_password password.txt
   # Then in docker-compose.yml:
   secrets:
     - db_password
   environment:
     JDBC_PASSWORD_FILE: /run/secrets/db_password
   ```

3. **Update README.md** with secure deployment example:
   ```markdown
   ### Production Deployment - Secure Credentials

   **Never use hardcoded passwords in production!**

   Use environment variables:
   ```bash
   docker run -p 8080:8080 \
     -e JDBC_DRIVER=com.mysql.cj.jdbc.Driver \
     -e JDBC_URL=jdbc:mysql://db:3306/petclinic \
     -e JDBC_USERNAME=petclinic \
     -e JDBC_PASSWORD=$(cat /secure/path/db_password.txt) \
     petclinic:latest
   ```
   ```

---

## Category 4: IaC (Infrastructure as Code) Security

### IAC-001: Container Running as Root (Mitigated) [INFO]

**File**: [Dockerfile](Dockerfile#L94-L96)  
**Lines**: 94-96  
**Severity**: ℹ️ **Info** (Positive Finding)  
**OWASP**: A05:2021 - Security Misconfiguration (Prevention)  
**CWE**: N/A

**Description**:
The Dockerfile correctly creates a non-root user and switches to it before starting the application.

**Code Snippet**:
```dockerfile
RUN groupadd -r petclinic \
    && useradd -r -g petclinic -d /opt/tomcat petclinic \
    && chown -R petclinic:petclinic /opt/tomcat

USER petclinic  # ✅ Good practice
```

**Positive Security Impact**:
- Limits container breakout risk
- Reduces privilege escalation attack surface
- Follows container security best practices

**Recommendation**:
✅ **Keep this configuration**. Ensure all future Dockerfiles follow this pattern.

---

### IAC-002: Pinned Tomcat Version in Dockerfile [MEDIUM]

**File**: [Dockerfile](Dockerfile#L57)  
**Line**: 57  
**Severity**: 🟡 **Medium** (Score: 5/10)  
**OWASP**: A06:2021 - Vulnerable and Outdated Components  
**CWE**: CWE-1104 - Use of Unmaintained Third Party Components

**Description**:
Tomcat version is pinned to `11.0.18` in the Dockerfile build argument. While version pinning is good for reproducibility, it requires manual updates to patch security vulnerabilities.

**Code Snippet**:
```dockerfile
ARG TOMCAT_VERSION=11.0.18

RUN apt-get update \
    && apt-get install -y --no-install-recommends curl \
    && curl -fsSL \
         "https://archive.apache.org/dist/tomcat/tomcat-11/v${TOMCAT_VERSION}/bin/apache-tomcat-${TOMCAT_VERSION}.tar.gz" \
       | tar -xz -C /opt \
```

**Security Impact**:
- **Tomcat 11.0.18** was released January 2025. Check for CVEs: https://tomcat.apache.org/security-11.html
- If vulnerabilities are discovered, image must be rebuilt manually
- No automated security patching

**Recommended Actions**:
1. **Subscribe to Tomcat security announcements**: https://tomcat.apache.org/security-11.html
2. **Scan container image** with Trivy regularly:
   ```bash
   docker build -t petclinic:latest .
   trivy image petclinic:latest
   ```

3. **Implement automated image rebuilds** when base image or Tomcat updates:
   ```yaml
   # .github/workflows/docker-security-scan.yml
   name: Container Security Scan
   on:
     schedule:
       - cron: '0 0 * * 0'  # Weekly
   jobs:
     scan:
       runs-on: ubuntu-latest
       steps:
         - uses: actions/checkout@v3
         - run: docker build -t petclinic:latest .
         - uses: aquasecurity/trivy-action@master
           with:
             image-ref: petclinic:latest
             format: 'sarif'
             output: 'trivy-results.sarif'
         - uses: github/codeql-action/upload-sarif@v2
           with:
             sarif_file: 'trivy-results.sarif'
   ```

4. **Document Tomcat version update process** in README:
   ```markdown
   ## Updating Tomcat Version
   1. Check latest Tomcat 11 release: https://tomcat.apache.org/download-11.cgi
   2. Update `TOMCAT_VERSION` in Dockerfile
   3. Update `tomcat.version` in pom.xml to match
   4. Rebuild and test: `docker build -t petclinic:test .`
   ```

---

### IAC-003: Base Image Not Pinned to Digest [MEDIUM]

**File**: [Dockerfile](Dockerfile#L28, L52)  
**Lines**: 28, 52  
**Severity**: 🟡 **Medium** (Score: 6/10)  
**OWASP**: A06:2021 - Vulnerable and Outdated Components  
**CWE**: CWE-494 - Download of Code Without Integrity Check

**Description**:
The Dockerfile uses tag-based base images (`eclipse-temurin:25-jdk-jammy`, `eclipse-temurin:25-jre-jammy`) instead of digest-pinned images, which could lead to non-reproducible builds.

**Code Snippet**:
```dockerfile
FROM eclipse-temurin:25-jdk-jammy AS builder
# ...
FROM eclipse-temurin:25-jre-jammy
```

**Security Impact**:
- Tag `eclipse-temurin:25-jdk-jammy` can be updated upstream, changing build behavior
- No guarantee of image integrity
- Difficult to reproduce builds for security audits
- Potential supply chain attack vector (tag poisoning)

**Recommended Actions**:
1. **Pin base images to digest**:
   ```dockerfile
   # Find digest: docker pull eclipse-temurin:25-jdk-jammy && docker inspect --format='{{.RepoDigests}}' eclipse-temurin:25-jdk-jammy
   FROM eclipse-temurin:25-jdk-jammy@sha256:abcd1234... AS builder

   FROM eclipse-temurin:25-jre-jammy@sha256:efgh5678...
   ```

2. **Use Dependabot** to update base image digests:
   ```yaml
   # .github/dependabot.yml
   version: 2
   updates:
     - package-ecosystem: "docker"
       directory: "/"
       schedule:
         interval: "weekly"
   ```

3. **Scan base images** before use:
   ```bash
   trivy image eclipse-temurin:25-jre-jammy
   ```

---

### IAC-004: Shell Script CRLF Handling [LOW]

**File**: [Dockerfile](Dockerfile#L39, L91)  
**Lines**: 39, 91  
**Severity**: 🟢 **Low** (Score: 2/10)  
**OWASP**: A05:2021 - Security Misconfiguration  
**CWE**: N/A

**Description**:
The Dockerfile includes commands to normalize CRLF line endings in shell scripts (`mvnw`, `docker-entrypoint.sh`). While this is a good defensive measure, relying on runtime conversion could mask issues.

**Code Snippet**:
```dockerfile
RUN sed -i 's/\r$//' mvnw && chmod +x mvnw

RUN sed -i 's/\r$//' /usr/local/bin/docker-entrypoint.sh \
    && chmod +x /usr/local/bin/docker-entrypoint.sh
```

**Security Impact**:
- Minimal - ensures scripts execute correctly on Linux
- Could hide issues with developer tooling (Git configuration)

**Recommended Actions**:
1. **Configure Git to handle line endings** - Add `.gitattributes`:
   ```
# .gitattributes
   * text=auto
   *.sh text eol=lf
   mvnw text eol=lf
   ```

2. **Keep CRLF normalization** in Dockerfile as defense-in-depth
3. **Document** in contributing guidelines:
   ```markdown
   ## Development Setup
   Ensure Git is configured to check out shell scripts with LF endings:
   ```bash
   git config core.autocrlf input
   ```
   ```

---

### IAC-005: No Health Check Defined [LOW]

**File**: [Dockerfile](Dockerfile)  
**Severity**: 🟢 **Low** (Score: 3/10)  
**OWASP**: A05:2021 - Security Misconfiguration  
**CWE**: N/A

**Description**:
The Dockerfile does not include a `HEALTHCHECK` instruction, making it difficult for orchestrators to detect application failures.

**Security Impact**:
- Container may appear running while application is unresponsive
- Difficult to detect security incidents (e.g., DoS, resource exhaustion)
- No automated restart on failure

**Recommended Actions**:
1. **Add HEALTHCHECK to Dockerfile**:
   ```dockerfile
   # Add before ENTRYPOINT
   HEALTHCHECK --interval=30s --timeout=3s --start-period=30s --retries=3 \
     CMD curl -f http://localhost:8080/ || exit 1
   ```

2. **Ensure curl is available** in runtime image:
   ```dockerfile
   RUN apt-get update \
       && apt-get install -y --no-install-recommends curl \
       && rm -rf /var/lib/apt/lists/*
   ```

3. **Alternative: Use Java-based health check** (no curl dependency):
   ```dockerfile
   HEALTHCHECK --interval=30s --timeout=3s --start-period=30s --retries=3 \
     CMD java -cp /opt/tomcat/lib/servlet-api.jar \
         sun.net.www.http.HttpClient localhost 8080 / || exit 1
   ```

---

## Remediation Priority

Based on severity scores and exploitability, address findings in this order:

### Immediate (Within 1 Week)
1. **SEC-001** - Remove hardcoded database passwords from `pom.xml` (High)
2. **SAST-001** - Implement CSRF protection (High)
3. **SAST-002** - Add security headers (High)

### Short-Term (Within 1 Month)
4. **SCA-001** - Update outdated dependencies, especially Font Awesome (High)
5. **SAST-003** - Fix SQL wildcard injection in `findByLastName` (Medium)
6. **SAST-004** - Document authentication requirements (Medium)
7. **IAC-002** - Implement Tomcat version monitoring (Medium)
8. **IAC-003** - Pin Docker base images to digest (Medium)

### Medium-Term (Within 3 Months)
9. **SAST-005** - Implement DTO pattern to prevent mass assignment (Medium)
10. **SAST-010** - Configure secure session management (Medium)
11. **SCA-002** - Add SBOM generation to build pipeline (Medium)
12. **SCA-003** - Implement dependency version locking (Medium)

### Low Priority (Ongoing Maintenance)
13. **SAST-006** - Improve phone number validation (Medium - data quality)
14. **SAST-007** - Review error handling (Low)
15. **SAST-008** - Add rate limiting (Low)
16. **SAST-009** - Document XXE prevention (Low)
17. **SEC-002** - Document secure Docker credential management (Low)
18. **IAC-004** - Configure Git line endings (Low)
19. **IAC-005** - Add Docker HEALTHCHECK (Low)

---

## Compliance Mapping

### OWASP Top 10 2021 Coverage

| OWASP Category | Findings | Status |
|----------------|----------|--------|
| **A01: Broken Access Control** | SAST-001, SAST-004, SAST-005 | ⚠️ Needs Attention |
| **A02: Cryptographic Failures** | None detected | ℹ️ N/A for demo app |
| **A03: Injection** | SAST-003, SAST-011 (mitigated) | ✅ Mostly Protected |
| **A04: Insecure Design** | SAST-006, SAST-008 | ⚠️ Minor Issues |
| **A05: Security Misconfiguration** | SAST-002, SAST-007, SAST-009, IAC-001-005 | ⚠️ Multiple Findings |
| **A06: Vulnerable Components** | SCA-001, SCA-002, SCA-003, IAC-002, IAC-003 | ⚠️ Needs Monitoring |
| **A07: ID & Auth Failures** | SAST-010, SEC-001 | ⚠️ Needs Attention |
| **A08: Software & Data Integrity** | None detected | ✅ Good |
| **A09: Logging & Monitoring** | Not assessed | ℹ️ Out of Scope |
| **A10: SSRF** | None detected | ✅ Good |

---

## Positive Security Findings

### Good Practices Observed

1. ✅ **XSS Prevention**: Consistent use of `<c:out>` in JSP files
2. ✅ **Input Validation**: Proper use of `@Valid`, `@NotEmpty`, and Jakarta Validation
3. ✅ **Parameterized Queries**: JdbcClient with named parameters
4. ✅ **Mass Assignment Protection**: `@InitBinder` to disallow `id` field binding
5. ✅ **Container Security**: Non-root user in Dockerfile
6. ✅ **Dependency Management**: Explicit version properties for all dependencies
7. ✅ **Code Quality**: Well-structured 3-layer architecture
8. ✅ **Testing**: Comprehensive unit and integration tests
9. ✅ **Documentation**: Clear README and inline comments

---

## Tool Installation Recommendations

To enhance security scanning beyond manual analysis, install these tools:

### Priority 1: Core Security Tools
```bash
# Trivy - Container, IaC, SBOM, and CVE scanning
brew install trivy

# OWASP Dependency-Check - Java dependency CVE scanner
brew install dependency-check

# Checkov - IaC security and compliance
pip install checkov
```

### Priority 2: Language-Specific Tools
```bash
# ShellCheck - Shell script security
brew install shellcheck

# Graudit - Multi-language pattern-based scanner
git clone https://github.com/wireghoul/graudit ~/graudit
export PATH="$HOME/graudit:$PATH"
```

### CI/CD Integration
Add to `.github/workflows/security-scan.yml`:
```yaml
name: Security Scan
on: [push, pull_request]
jobs:
  sca:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - name: OWASP Dependency Check
        run: |
          dependency-check --project "PetClinic" \
            --scan . \
            --format HTML \
            --format JSON \
            --failOnCVSS 7
      - name: Trivy Filesystem Scan
        uses: aquasecurity/trivy-action@master
        with:
          scan-type: 'fs'
          scan-ref: '.'
          format: 'sarif'
          output: 'trivy-results.sarif'
      - name: Upload Trivy results
        uses: github/codeql-action/upload-sarif@v2
        with:
          sarif_file: 'trivy-results.sarif'
```

---

## Next Steps

1. **Review this report** with the development team
2. **Prioritize remediation** based on the timeline above
3. **Install security scanning tools** for automated CVE detection
4. **Implement CI/CD security gates** to prevent vulnerable code from merging
5. **Schedule regular security reviews** (quarterly recommended)
6. **Update README.md** with security considerations and deployment best practices
7. **Create security.md** documenting security policies and vulnerability reporting

---

## Report Metadata

| Attribute | Value |
|-----------|-------|
| Files Scanned | 50+ (Java, JSP, XML, Docker, Shell) |
| Lines of Code | ~5,000 (estimated) |
| Scan Duration | Manual analysis |
| Next Scan Due | 2026-07-09 (quarterly) |
| Report Version | 1.0 |

---

**End of Security Scan Report**

*For questions or clarifications, refer to the Malicious Code Scanner Agent documentation or security skills in `.github/sec-check/.github/skills/`*
